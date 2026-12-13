"""TimesFM 서버의 REST(/predict)와 MCP(/mcp) 도구를 같은 입력으로 시험한다.

사용: (agents conda 환경) python test_mcp.py
서버가 http://127.0.0.1:8081 에 떠 있어야 한다.
"""

import asyncio
import csv
import json
import math
import sys
import urllib.request
from pathlib import Path

from mcp import Client

BASE = "http://127.0.0.1:8081"
HERE = Path(__file__).resolve().parent
CSV_PATH = HERE / "sample.csv"
HORIZON = 12

failures = []


def check(name, ok, detail=""):
    print(f"[{'PASS' if ok else 'FAIL'}] {name}" + (f" - {detail}" if detail else ""))
    if not ok:
        failures.append(name)


def make_series(n=200):
    # 추세 + 주기 30 의 사인파. 결과가 그럴듯한지 눈으로도 볼 수 있게 단순하게 만든다.
    return [round(100 + 0.2 * i + 5 * math.sin(2 * math.pi * i / 30), 4) for i in range(n)]


def write_csv(values):
    with CSV_PATH.open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["date", "close"])
        for i, v in enumerate(values):
            w.writerow([f"day{i:03d}", v])


def rest_predict(values):
    body = json.dumps({"context": values, "horizon": HORIZON, "return_quantiles": True}).encode()
    req = urllib.request.Request(f"{BASE}/predict", data=body, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=600) as r:
        return json.load(r)


def payload(result):
    if result.structured_content is not None:
        data = result.structured_content
        return data.get("result", data) if isinstance(data, dict) else data
    return json.loads(result.content[0].text)


def error_text(result):
    return " ".join(getattr(c, "text", "") for c in result.content)


def close(a, b, tol=1e-4):
    return len(a) == len(b) and all(abs(x - y) <= tol * max(1.0, abs(x)) for x, y in zip(a, b))


async def main():
    with urllib.request.urlopen(f"{BASE}/health", timeout=10) as r:
        check("GET /health", json.load(r).get("status") == "ok")

    values = make_series()
    write_csv(values)
    rest = rest_predict(values)
    check("POST /predict", len(rest["forecast"]) == HORIZON, f"forecast[:3]={rest['forecast'][:3]}")

    async with Client(f"{BASE}/mcp") as client:
        names = sorted(t.name for t in (await client.list_tools()).tools)
        check("MCP 도구 목록", names == ["forecast", "forecast_csv"], str(names))

        r = await client.call_tool("forecast", {"values": values, "horizon": HORIZON})
        check("forecast 호출", not r.is_error, error_text(r) if r.is_error else "")
        f1 = payload(r)
        check("forecast == /predict", close(f1["forecast"], rest["forecast"]))
        q = f1.get("quantiles", {})
        check("분위수 p10~p90", sorted(q) == sorted(f"p{p}" for p in range(10, 100, 10))
              and all(len(v) == HORIZON for v in q.values()), f"keys={sorted(q)}")
        check("p10 <= p50 <= p90", all(a <= b <= c for a, b, c in zip(q["p10"], q["p50"], q["p90"])))
        print("    input_summary:", f1["input_summary"])

        r = await client.call_tool("forecast_csv", {"path": str(CSV_PATH), "column": "close", "horizon": HORIZON})
        check("forecast_csv 호출", not r.is_error, error_text(r) if r.is_error else "")
        f2 = payload(r)
        check("forecast_csv == forecast", close(f2["forecast"], f1["forecast"]))
        print("    input_summary:", f2["input_summary"])

        r = await client.call_tool("forecast_csv", {"path": str(CSV_PATH), "column": "close", "horizon": HORIZON, "last_n": 50})
        s = payload(r)["input_summary"] if not r.is_error else {}
        check("last_n=50", s.get("count") == 50 and s.get("first") == values[-50], str(s))

        r = await client.call_tool("forecast_csv", {"path": r"C:\Windows\win.ini", "column": "x", "horizon": 3})
        check("허용 폴더 밖 거부", r.is_error and "허용된 폴더 밖" in error_text(r), error_text(r)[:120])

        r = await client.call_tool("forecast_csv", {"path": str(CSV_PATH), "column": "volume", "horizon": 3})
        check("없는 열 거부", r.is_error and "volume" in error_text(r), error_text(r)[:120])

        r = await client.call_tool("forecast", {"values": [1.0], "horizon": 3})
        check("값 1개 거부", r.is_error, error_text(r)[:120])

    print(f"\n{'모두 통과' if not failures else '실패: ' + ', '.join(failures)}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(asyncio.run(main()))
