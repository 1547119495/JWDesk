# main.py
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from login_service import (
    simulate_login,
    get_exam_schedule,
    get_grades,
    get_attendance,
    download_transcript
)
from typing import Dict
import uuid
from fastapi.responses import StreamingResponse
import io
from urllib.parse import quote  # 👈 新增导入

app = FastAPI(title="教务系统代理 API")

SESSION_STORE: Dict[str, dict] = {}


class LoginRequest(BaseModel):
    username: str
    password: str


class QueryRequest(BaseModel):
    token: str
    xnm: str = "2024"
    xqm: str = "12"


@app.post("/login")
def login_api(request: LoginRequest):
    result = simulate_login(request.username, request.password)
    if result["success"]:
        token = str(uuid.uuid4())
        SESSION_STORE[token] = {
            "cookies": result["cookies"],
            "user_id": result["user_id"]
        }
        return {
            "code": 200,
            "message": "登录成功",
            "data": {
                "token": token,
                "user_id": result["user_id"]
            }
        }
    else:
        raise HTTPException(status_code=401, detail=result["message"])


@app.post("/exam-schedule")
def exam_schedule_api(request: QueryRequest):
    token = request.token
    if token not in SESSION_STORE:
        raise HTTPException(status_code=401, detail="无效或过期的 token")
    session_info = SESSION_STORE[token]
    result = get_exam_schedule(session_info["cookies"], request.xnm, request.xqm)
    if result["success"]:
        return {"code": 200, "message": "查询成功", "data": result["exams"]}
    else:
        raise HTTPException(status_code=500, detail=result["message"])


@app.post("/grades")
def grades_api(request: QueryRequest):
    token = request.token
    if token not in SESSION_STORE:
        raise HTTPException(status_code=401, detail="无效或过期的 token")
    session_info = SESSION_STORE[token]
    result = get_grades(session_info["cookies"], request.xnm, request.xqm)
    if result["success"]:
        return {"code": 200, "message": "查询成功", "data": result["grades"]}
    else:
        raise HTTPException(status_code=500, detail=result["message"])


@app.post("/attendance")
def attendance_api(request: QueryRequest):
    token = request.token
    if token not in SESSION_STORE:
        raise HTTPException(status_code=401, detail="无效或过期的 token")
    session_info = SESSION_STORE[token]
    result = get_attendance(session_info["cookies"], request.xnm, request.xqm)
    if result["success"]:
        return {"code": 200, "message": "查询成功", "data": result["attendance"]}
    else:
        raise HTTPException(status_code=500, detail=result["message"])


# ========================
# 新增：成绩单 PDF 下载接口（已修复中文文件名问题）
# ========================
@app.post("/transcript")
def transcript_api(request: QueryRequest):
    token = request.token
    if token not in SESSION_STORE:
        raise HTTPException(status_code=401, detail="无效或过期的 token")

    session_info = SESSION_STORE[token]
    student_id = session_info["user_id"]

    if not student_id:
        raise HTTPException(status_code=400, detail="未获取到学号")

    result = download_transcript(session_info["cookies"], student_id)

    if not result["success"]:
        raise HTTPException(status_code=500, detail=result["message"])

    pdf_stream = io.BytesIO(result["pdf_data"])
    filename = result["filename"]

    # ✅ 安全处理含中文的文件名：RFC 5987 标准
    safe_filename = quote(filename.encode('utf-8'))
    headers = {
        "Content-Disposition": f"attachment; filename*=UTF-8''{safe_filename}"
    }

    return StreamingResponse(
        pdf_stream,
        media_type='application/pdf',
        headers=headers
    )


# CORS 支持
from fastapi.middleware.cors import CORSMiddleware

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)