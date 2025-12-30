# login_service.py
import requests
from bs4 import BeautifulSoup
import time
import re
from base64 import b64decode
from Crypto.PublicKey import RSA
from Crypto.Cipher import PKCS1_v1_5
import binascii
from utils import hex2b64
from typing import Dict, Any
import io

BASE_URL = "https://jwpd.jsei.edu.cn"
USER_AGENT = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36"


def simulate_login(username: str, password: str) -> Dict[str, Any]:
    session = requests.Session()
    session.headers.update({
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
        'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
        'Accept-Language': 'zh-CN,zh;q=0.9',
        'Connection': 'keep-alive',
        'Upgrade-Insecure-Requests': '1',
    })

    try:
        login_page_url = f"{BASE_URL}/jwglxt/xtgl/login_slogin.html"
        timestamp_ms = int(time.time() * 1000)
        login_page_resp = session.get(login_page_url, params={"time": timestamp_ms - 10000})
        login_page_resp.raise_for_status()

        soup = BeautifulSoup(login_page_resp.text, 'html.parser')
        csrftoken = None
        csrf_input = soup.find('input', {'id': 'csrftoken'})
        if csrf_input:
            csrftoken = csrf_input.get('value')
        else:
            csrf_match = re.search(r'csrfToken\s*=\s*"([^"]+)"', login_page_resp.text)
            if csrf_match:
                csrftoken = csrf_match.group(1)

        if not csrftoken:
            return {"success": False, "message": "无法获取 csrftoken", "cookies": {}, "user_id": ""}

        public_key_resp = session.get(f"{BASE_URL}/jwglxt/xtgl/login_getPublicKey.html", params={"time": timestamp_ms})
        public_key_resp.raise_for_status()
        key_data = public_key_resp.json()
        modulus_b64 = key_data['modulus']
        exponent_b64 = key_data['exponent']

        modulus_bytes = b64decode(modulus_b64)
        exponent_bytes = b64decode(exponent_b64)
        n = int.from_bytes(modulus_bytes, 'big')
        e = int.from_bytes(exponent_bytes, 'big')
        key = RSA.construct((n, e))
        cipher = PKCS1_v1_5.new(key)
        ciphertext_bytes = cipher.encrypt(password.encode('utf-8'))
        hex_ciphertext = binascii.hexlify(ciphertext_bytes).decode('utf-8')
        encrypted_password_b64 = hex2b64(hex_ciphertext)

        login_action_url = f"{BASE_URL}/jwglxt/xtgl/login_slogin.html"
        login_data = {
            'csrftoken': csrftoken,
            'language': 'zh_CN',
            'yhm': username,
            'mm': encrypted_password_b64
        }

        session.headers.update({
            'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
            'Origin': BASE_URL,
            'Referer': f'{login_page_url}?time={timestamp_ms - 10000}',
            'X-Requested-With': 'XMLHttpRequest',
        })

        login_resp = session.post(login_action_url, data=login_data, params={"time": int(time.time() * 1000)})
        login_resp.raise_for_status()

        soup = BeautifulSoup(login_resp.text, 'html.parser')
        session_user_key_input = soup.find('input', {'id': 'sessionUserKey'})
        if session_user_key_input:
            user_id = session_user_key_input.get('value')
            return {
                "success": True,
                "message": "登录成功",
                "cookies": dict(session.cookies),
                "user_id": user_id
            }
        else:
            return {"success": False, "message": "用户名或密码错误", "cookies": {}, "user_id": ""}

    except Exception as e:
        return {"success": False, "message": f"登录异常: {str(e)}", "cookies": {}, "user_id": ""}


def get_exam_schedule(cookies: Dict[str, str], xnm: str = "2024", xqm: str = "12") -> Dict[str, Any]:
    url = f"{BASE_URL}/jwglxt/kwgl/kscx_cxXsksxxIndex.html"
    params = {'doType': "query", 'gnmkdm': "N358105"}
    payload = {
        'xnm': xnm,
        'xqm': xqm,
        'ksmcdmb_id': "",
        'kch': "",
        'kc': "",
        'ksrq': "",
        'kkbm_id': "",
        '_search': "false",
        'nd': str(int(time.time() * 1000)),
        'queryModel.showCount': "100",
        'queryModel.currentPage': "1",
        'queryModel.sortName': "",
        'queryModel.sortOrder': "asc",
        'time': "0"
    }

    headers = {
        'User-Agent': USER_AGENT,
        'Accept': "application/json, text/javascript, */*; q=0.01",
        'X-Requested-With': "XMLHttpRequest",
        'Origin': BASE_URL,
        'Referer': f"{BASE_URL}/jwglxt/kwgl/kscx_cxXsksxxIndex.html?gnmkdm=N358105&layout=default",
        'Accept-Language': "zh-CN,zh;q=0.9",
    }

    session = requests.Session()
    session.cookies.update(cookies)
    session.headers.update(headers)

    try:
        response = session.post(url, params=params, data=payload)
        response.raise_for_status()
        data = response.json()
        exams = []
        for item in data.get("items", []):
            kcmc = item.get("kcmc", "未知课程")
            kssj = item.get("kssj", "")
            if "(" in kssj:
                exam_date, exam_time = kssj.split("(", 1)
                exam_time = exam_time.rstrip(")")
            else:
                exam_date = kssj
                exam_time = ""
            exams.append({
                "course_name": kcmc,
                "exam_date": exam_date,
                "exam_time": exam_time,
                "location": item.get("cdmc", "未指定"),
                "seat_number": item.get("zwh", "未分配"),
                "exam_type": item.get("ksfs", "未指定")
            })
        return {"success": True, "exams": exams}
    except Exception as e:
        return {"success": False, "message": f"查询考试信息失败: {str(e)}"}


def get_grades(cookies: Dict[str, str], xnm: str = "2024", xqm: str = "12") -> Dict[str, Any]:
    url = f"{BASE_URL}/jwglxt/cjcx/cjcx_cxXsgrcj.html"
    params = {'doType': "query", 'gnmkdm': "N305005"}
    payload = {
        'xnm': xnm,
        'xqm': xqm,
        'sfzgcj': "",
        'kcbj': "",
        '_search': "false",
        'nd': str(int(time.time() * 1000)),
        'queryModel.showCount': "100",
        'queryModel.currentPage': "1",
        'queryModel.sortName': "",
        'queryModel.sortOrder': "asc",
        'time': "0"
    }

    headers = {
        'User-Agent': USER_AGENT,
        'Accept': "application/json, text/javascript, */*; q=0.01",
        'X-Requested-With': "XMLHttpRequest",
        'Origin': BASE_URL,
        'Referer': f"{BASE_URL}/jwglxt/cjcx/cxDgXscj.html?gnmkdm=N305005&layout=default",
        'Accept-Language': "zh-CN,zh;q=0.9",
    }

    session = requests.Session()
    session.cookies.update(cookies)
    session.headers.update(headers)

    try:
        response = session.post(url, params=params, data=payload)
        response.raise_for_status()
        data = response.json()
        grades = []
        for item in data.get("items", []):
            grades.append({
                "academic_year": item.get("xnmmc", ""),
                "semester": item.get("xqmmc", ""),
                "course_name": item.get("kcmc", "未知课程"),
                "score": item.get("cj", "无"),
                "credit": item.get("xf", ""),
                "grade_point": item.get("jd", ""),
                "exam_type": item.get("ksxzmc", ""),
                "course_code": item.get("kch", "")
            })
        return {"success": True, "grades": grades}
    except Exception as e:
        return {"success": False, "message": f"查询成绩失败: {str(e)}"}


def get_attendance(cookies: Dict[str, str], xnm: str = "2025", xqm: str = "3") -> Dict[str, Any]:
    url = f"{BASE_URL}/jwglxt/jxdmgl/jxdmqkcx_cxJxdmqkcxIndex.html"
    params = {
        'doType': "query",
        'gnmkdm': "N254315"
    }

    payload = {
        'xnm': xnm,
        'xqm': xqm,
        'kssj': "",
        'jssj': "",
        'kcmc': "",
        '_search': "false",
        'nd': str(int(time.time() * 1000)),
        'queryModel.showCount': "100",
        'queryModel.currentPage': "1",
        'queryModel.sortName': " ",
        'queryModel.sortOrder': "asc",
        'time': "0"
    }

    headers = {
        'User-Agent': USER_AGENT,
        'Accept': "application/json, text/javascript, */*; q=0.01",
        'X-Requested-With': "XMLHttpRequest",
        'Origin': BASE_URL,
        'Referer': f"{BASE_URL}/jwglxt/jxdmgl/jxdmqkcx_cxJxdmqkcxIndex.html?gnmkdm=N254315&layout=default",
        'Accept-Language': "zh-CN,zh;q=0.9",
    }

    session = requests.Session()
    session.cookies.update(cookies)
    session.headers.update(headers)

    try:
        response = session.post(url, params=params, data=payload)
        response.raise_for_status()

        try:
            data = response.json()
        except ValueError:
            return {
                "success": False,
                "message": f"非 JSON 响应。状态码: {response.status_code}, 内容: {response.text[:300]}"
            }

        if not isinstance(data, dict):
            return {
                "success": False,
                "message": f"JSON 格式错误，期望对象，得到 {type(data).__name__}"
            }

        attendance_records = []
        for item in data.get("items", []):
            if not isinstance(item, dict):
                continue
            attendance_records.append({
                "academic_year": item.get("xnmc", ""),
                "course_name": item.get("kcmc", "未知课程"),
                "normal": item.get("cs_01", 0),
                "late": item.get("cs_02", 0),
                "early_leave": item.get("cs_03", 0),
                "absent": item.get("cs_04", 0),
                "leave": item.get("cs_05", 0)
            })

        return {"success": True, "attendance": attendance_records}

    except Exception as e:
        return {"success": False, "message": f"查询点名情况失败: {str(e)}"}


# ========================
# 新增：成绩单 PDF 下载函数
# ========================
def download_transcript(cookies: Dict[str, str], student_id: str) -> Dict[str, Any]:
    """
    使用已登录的 cookies 下载成绩单 PDF
    """
    headers = {
        'User-Agent': USER_AGENT,
        'Accept': "application/json, text/javascript, */*; q=0.01",
        'Accept-Encoding': "gzip, deflate, br, zstd",
        'Accept-Language': "zh-CN,zh;q=0.9",
        'Sec-Fetch-Site': "same-origin",
        'Sec-Fetch-Mode': "cors",
        'Sec-Fetch-Dest': "empty",
        'Referer': "https://jwpd.jsei.edu.cn/jwglxt/bysxxcx/xscjzbdy_cxXscjzbdyIndex.html?gnmkdm=N558020&layout=default",
        'Origin': BASE_URL,
        'X-Requested-With': "XMLHttpRequest",
        'sec-ch-ua': '"Google Chrome";v="143", "Chromium";v="143", "Not A(Brand";v="24"',
        'sec-ch-ua-mobile': "?0",
        'sec-ch-ua-platform': '"Windows"'
    }

    session = requests.Session()
    session.headers.update(headers)

    # 设置 cookies
    for name, value in cookies.items():
        session.cookies.set(name, value, domain="jwpd.jsei.edu.cn")

    # Step 1: 触发生成
    url_generate = f"{BASE_URL}/jwglxt/bysxxcx/xscjzbdy_dyList.html"
    payload = {
        'gsdygx': "12805-zw-mrgs",
        'ids': student_id,
        'wjlx': "pdf"
    }
    params = {'gnmkdm': 'N558020'}

    try:
        resp1 = session.post(url_generate, params=params, data=payload, timeout=15)
        if resp1.status_code != 200:
            return {"success": False, "message": f"生成请求失败: {resp1.status_code}"}

        # 提取 PDF 文件名
        pdf_match = re.search(r'score_\d+_\d+\.pdf', resp1.text)
        if not pdf_match:
            url_match = re.search(r'(scorePrint/score_\d+_\d+\.pdf)', resp1.text)
            if not url_match:
                return {"success": False, "message": "未在响应中找到 PDF 文件名"}
            pdf_filename = url_match.group(1).split('/')[-1]
        else:
            pdf_filename = pdf_match.group(0)

        # Step 2: 下载 PDF
        pdf_url = f"{BASE_URL}/jwglxt/templete/scorePrint/{pdf_filename}"
        resp2 = session.get(pdf_url, timeout=15)

        if resp2.status_code != 200:
            return {"success": False, "message": f"PDF 下载失败: {resp2.status_code}"}

        content_type = resp2.headers.get('Content-Type', '')
        if 'application/pdf' not in content_type and len(resp2.content) < 1000:
            return {"success": False, "message": "返回内容非 PDF"}

        return {
            "success": True,
            "pdf_data": resp2.content,  # bytes
            "filename": f"成绩单_{student_id}.pdf"
        }

    except Exception as e:
        return {"success": False, "message": f"异常: {str(e)}"}