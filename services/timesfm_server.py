"""TimesFM-3.0을 상시 로드해두고 HTTP와 MCP로 시계열 예측을 제공하는 경량 서버.

llama-server(Qwen)와 같은 방식으로 백그라운드에 띄워둔다. 모델은 프로세스 생애주기 동안
한 번만 로드하고, REST(/predict)와 MCP(/mcp)가 같은 모델을 함께 쓴다.

실행:
    (agents conda 환경에서) uvicorn timesfm_server:app --host 127.0.0.1 --port 8081

주요 엔드포인트:
    GET  /health   - 헬스체크 (모델 로드 완료 여부)
    POST /predict  - 시계열 예측 (REST)
    /mcp           - MCP (streamable HTTP). 도구: forecast, forecast_csv
                     Hermes 와 Claude Code 가 http://127.0.0.1:8081/mcp 로 연결한다.

환경 변수:
    TIMESFM_MODEL_PATH         - 모델 폴더
    TIMESFM_MCP_ALLOWED_DIRS   - forecast_csv 가 읽을 수 있는 폴더 목록 (';' 로 구분)
"""

from __future__ import annotations

import contextlib
import csv
import logging
import os
import threading
from pathlib import Path
from typing import Optional

import numpy as np
from fastapi import FastAPI, HTTPException
from mcp.server.mcpserver import MCPServer
from mcp.server.mcpserver.exceptions import ToolError
from pydantic import BaseModel, Field

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
logger = logging.getLogger("timesfm_server")

MODEL_PATH = os.environ.get(
    "TIMESFM_MODEL_PATH", r"D:\dev\project_agents\models\timesfm-3.0"
)
ALLOWED_DIRS = [
    Path(p).resolve()
    for p in os.environ.get(
        "TIMESFM_MCP_ALLOWED_DIRS",
        r"D:\dev\project_agents\data;D:\dev\project_agents\work",
    ).split(";")
    if p.strip()
]

MAX_HORIZON = 512
MAX_CONTEXT = 15360  # timesfm3 의 _MAX_CONTEXT_LENGTH. 더 길면 모델이 최근 값만 쓴다.
QUANTILE_LEVELS = [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9]  # timesfm3 기본 분위수

_forecaster = None
_load_lock = threading.Lock()
_predict_lock = threading.Lock()


def get_forecaster():
    """지연 로딩 + 싱글턴. 서버 프로세스 생애주기 동안 한 번만 모델을 로드한다."""
    global _forecaster
    with _load_lock:
        if _forecaster is None:
            import torch
            from timesfm3 import TimesFM3Forecaster

            device = "cuda" if torch.cuda.is_available() else "cpu"
            logger.info("Loading TimesFM-3.0 from %s on device=%s ...", MODEL_PATH, device)
            _forecaster = TimesFM3Forecaster.from_pretrained(MODEL_PATH, per_core_batch_size=4)
            logger.info("TimesFM-3.0 loaded (device=%s).", _forecaster.device)
    return _forecaster


def run_forecast(values: list[float], horizon: int, return_quantiles: bool):
    """REST 와 MCP 가 함께 쓰는 예측 함수. 같은 모델을 동시에 두 요청이 쓰지 않도록 잠근다."""
    forecaster = get_forecaster()
    context = np.asarray(values, dtype=np.float32)
    with _predict_lock:
        return forecaster.predict(
            context=context, horizon=horizon, return_quantiles=return_quantiles
        )


# ---------------------------------------------------------------- MCP

mcp = MCPServer(
    name="timesfm",
    instructions=(
        "TimesFM-3.0 시계열 예측 도구. 과거 값(오래된 값부터)을 주면 다음 horizon 스텝을 예측한다. "
        "값이 수십 개를 넘으면 숫자를 옮겨 적지 말고 CSV 파일로 forecast_csv 를 쓴다. "
        "결과의 input_summary 로 맞는 데이터를 넣었는지 확인한다."
    ),
)


def _check_inputs(values: list[float], horizon: int) -> None:
    if len(values) < 2:
        raise ToolError("값이 최소 2개 이상 필요합니다.")
    if not 1 <= horizon <= MAX_HORIZON:
        raise ToolError(f"horizon 은 1~{MAX_HORIZON} 사이여야 합니다: {horizon}")
    if not np.all(np.isfinite(values)):
        raise ToolError("값에 NaN 또는 무한대가 있습니다.")


def _quantiles_by_level(q: np.ndarray, horizon: int) -> dict[str, list[float]]:
    """모델 출력 분위수를 {"p10": [...], ..., "p90": [...]} 로 바꾼다."""
    q = np.asarray(q)
    q = q.reshape(-1, q.shape[-1]) if q.ndim > 2 else q
    n = len(QUANTILE_LEVELS)
    if q.shape == (horizon, n):
        q = q.T
    elif q.shape != (n, horizon):
        raise ToolError(f"예상하지 못한 분위수 형태: {q.shape}")
    return {f"p{round(lv * 100)}": q[i].tolist() for i, lv in enumerate(QUANTILE_LEVELS)}


def _forecast_result(values: list[float], horizon: int, return_quantiles: bool, source: str) -> dict:
    out = run_forecast(values, horizon, return_quantiles)
    result = {
        "forecast": out.forecast.tolist(),
        "input_summary": {
            "source": source,
            "count": len(values),
            "used_count": min(len(values), MAX_CONTEXT),
            "first": values[0],
            "last": values[-1],
            "horizon": horizon,
        },
    }
    if return_quantiles and out.quantiles is not None:
        result["quantiles"] = _quantiles_by_level(out.quantiles, horizon)
    return result


@mcp.tool()
def forecast(values: list[float], horizon: int, return_quantiles: bool = True) -> dict:
    """시계열 값 목록으로 미래를 예측한다.

    Args:
        values: 과거 값. 시간순(오래된 값부터), 최소 2개. 수십 개를 넘으면 forecast_csv 를 쓴다.
        horizon: 예측할 미래 스텝 수 (1~512).
        return_quantiles: 참이면 p10~p90 분위수 구간도 돌려준다.

    Returns:
        forecast(예측값, 중앙값 기준), quantiles(p10~p90), input_summary(입력 개수·첫 값·마지막 값).
    """
    _check_inputs(values, horizon)
    return _forecast_result(values, horizon, return_quantiles, source="values")


def _resolve_allowed(path: str) -> Path:
    p = Path(path).resolve()
    if not any(p.is_relative_to(d) for d in ALLOWED_DIRS):
        allowed = ", ".join(str(d) for d in ALLOWED_DIRS)
        raise ToolError(f"허용된 폴더 밖의 파일입니다: {p} (허용: {allowed})")
    if not p.is_file():
        raise ToolError(f"파일이 없습니다: {p}")
    return p


def _read_csv_column(p: Path, column: str) -> list[float]:
    with p.open(newline="", encoding="utf-8-sig") as f:
        reader = csv.DictReader(f)
        if reader.fieldnames is None or column not in reader.fieldnames:
            raise ToolError(f"열 '{column}' 이 없습니다. 있는 열: {reader.fieldnames}")
        values = []
        for row_no, row in enumerate(reader, start=2):  # 1행은 머리글
            raw = (row.get(column) or "").strip().replace(",", "")
            if raw == "":
                raise ToolError(f"{row_no}행의 '{column}' 값이 비어 있습니다.")
            try:
                values.append(float(raw))
            except ValueError:
                raise ToolError(f"{row_no}행의 '{column}' 값을 숫자로 읽을 수 없습니다: {raw!r}") from None
    return values


@mcp.tool()
def forecast_csv(
    path: str,
    column: str,
    horizon: int,
    last_n: Optional[int] = None,
    return_quantiles: bool = True,
) -> dict:
    """CSV 파일의 한 열을 시계열로 읽어 미래를 예측한다.

    Args:
        path: CSV 파일 경로. 허용 폴더(D:\\dev\\project_agents\\data, D:\\dev\\project_agents\\work) 안만 읽는다.
            첫 행은 열 이름이고, 행은 파일에 적힌 순서(오래된 것부터)로 본다.
        column: 예측할 값이 든 열 이름.
        horizon: 예측할 미래 스텝 수 (1~512).
        last_n: 주면 마지막 N행만 쓴다.
        return_quantiles: 참이면 p10~p90 분위수 구간도 돌려준다.

    Returns:
        forecast(예측값, 중앙값 기준), quantiles(p10~p90), input_summary(파일·개수·첫 값·마지막 값).
    """
    p = _resolve_allowed(path)
    values = _read_csv_column(p, column)
    if last_n is not None:
        if last_n < 2:
            raise ToolError("last_n 은 2 이상이어야 합니다.")
        values = values[-last_n:]
    _check_inputs(values, horizon)
    return _forecast_result(values, horizon, return_quantiles, source=f"{p} [{column}]")


# MCP 앱은 FastAPI 보다 먼저 만들어야 session_manager 를 lifespan 에서 쓸 수 있다.
mcp_http_app = mcp.streamable_http_app(streamable_http_path="/mcp")


@contextlib.asynccontextmanager
async def lifespan(_app: FastAPI):
    async with mcp.session_manager.run():
        yield


# ---------------------------------------------------------------- REST

app = FastAPI(title="TimesFM-3.0 Forecast Server", lifespan=lifespan)


class PredictRequest(BaseModel):
    context: list[float] = Field(..., description="과거 시계열 값 (시간순, 오래된 값부터)")
    horizon: int = Field(..., gt=0, le=MAX_HORIZON, description="예측할 미래 스텝 수")
    return_quantiles: bool = Field(
        default=True, description="p10~p90 등 분위수 구간도 함께 반환할지 여부"
    )


class PredictResponse(BaseModel):
    forecast: list[float]
    quantiles: Optional[list[list[float]]] = None


@app.get("/health")
def health():
    return {"status": "ok", "model_loaded": _forecaster is not None}


@app.post("/predict", response_model=PredictResponse)
def predict(req: PredictRequest):
    if len(req.context) < 2:
        raise HTTPException(status_code=400, detail="context는 최소 2개 이상의 값이 필요합니다.")

    try:
        out = run_forecast(req.context, req.horizon, req.return_quantiles)
    except Exception as exc:  # noqa: BLE001 - 예측 실패를 그대로 클라이언트에 알림
        logger.exception("forecast failed")
        raise HTTPException(status_code=500, detail=str(exc)) from exc

    quantiles = out.quantiles.tolist() if req.return_quantiles and out.quantiles is not None else None
    return PredictResponse(forecast=out.forecast.tolist(), quantiles=quantiles)


# /health, /predict 를 먼저 등록했으므로 그 외 경로(/mcp)만 MCP 앱으로 간다.
app.mount("/", mcp_http_app)


if __name__ == "__main__":
    import uvicorn

    uvicorn.run(app, host="127.0.0.1", port=8081)
