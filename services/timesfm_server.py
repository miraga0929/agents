"""TimesFM-3.0을 상시 로드해두고 HTTP로 시계열 예측을 제공하는 경량 서버.

llama-server(Qwen)와 같은 방식으로 백그라운드에 띄워두고, Hermes Agent가 스킬을 통해
호출한다. 모델을 요청마다 새로 로드하지 않도록 프로세스 시작 시 한 번만 로드한다.

실행:
    (agents conda 환경에서) uvicorn timesfm_server:app --host 127.0.0.1 --port 8081

주요 엔드포인트:
    GET  /health   - 헬스체크 (모델 로드 완료 여부)
    POST /predict  - 시계열 예측
"""

from __future__ import annotations

import logging
import os
from typing import Optional

import numpy as np
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
logger = logging.getLogger("timesfm_server")

MODEL_PATH = os.environ.get(
    "TIMESFM_MODEL_PATH", r"D:\dev\project_agents\models\timesfm-3.0"
)

app = FastAPI(title="TimesFM-3.0 Forecast Server")

_forecaster = None


def get_forecaster():
    """지연 로딩 + 싱글턴. 서버 프로세스 생애주기 동안 한 번만 모델을 로드한다."""
    global _forecaster
    if _forecaster is None:
        import torch
        from timesfm3 import TimesFM3Forecaster

        device = "cuda" if torch.cuda.is_available() else "cpu"
        logger.info("Loading TimesFM-3.0 from %s on device=%s ...", MODEL_PATH, device)
        _forecaster = TimesFM3Forecaster.from_pretrained(MODEL_PATH, per_core_batch_size=4)
        logger.info("TimesFM-3.0 loaded (device=%s).", _forecaster.device)
    return _forecaster


class PredictRequest(BaseModel):
    context: list[float] = Field(..., description="과거 시계열 값 (시간순, 오래된 값부터)")
    horizon: int = Field(..., gt=0, le=512, description="예측할 미래 스텝 수")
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

    forecaster = get_forecaster()
    context = np.asarray(req.context, dtype=np.float32)

    try:
        out = forecaster.predict(
            context=context,
            horizon=req.horizon,
            return_quantiles=req.return_quantiles,
        )
    except Exception as exc:  # noqa: BLE001 - 예측 실패를 그대로 클라이언트에 알림
        logger.exception("forecast failed")
        raise HTTPException(status_code=500, detail=str(exc)) from exc

    quantiles = out.quantiles.tolist() if req.return_quantiles and out.quantiles is not None else None
    return PredictResponse(forecast=out.forecast.tolist(), quantiles=quantiles)


if __name__ == "__main__":
    import uvicorn

    uvicorn.run(app, host="127.0.0.1", port=8081)
