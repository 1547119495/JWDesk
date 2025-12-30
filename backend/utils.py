# utils.py
def hex2b64(hex_str):
    """
    将十六进制字符串转换为 Base64 字符串，模仿 JS 中的 hex2b64 函数行为。
    这个实现需要与教务系统前端 JavaScript 的 hex2b64 完全一致。
    """
    # JS 中的 b64map 和 b64pad
    b64map = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    b64pad = "="

    ret = ""
    i = 0

    # 每处理 3 个十六进制字符 (12位二进制)
    while i + 3 <= len(hex_str):
        # 取 3 位 hex (12 bits)
        c = int(hex_str[i:i + 3], 16)
        # 高 6 位
        ret += b64map[(c >> 6) & 0x3F]
        # 低 6 位
        ret += b64map[c & 0x3F]
        i += 3

    # 处理剩余的 1 个或 2 个十六进制字符
    if i + 1 == len(hex_str):
        # 剩 1 个 hex 字符 (4 bits)
        c = int(hex_str[i:i + 1], 16)
        # 左移 2 位变成 6 位，然后查表
        ret += b64map[(c << 2) & 0x3F]
    elif i + 2 == len(hex_str):
        # 剩 2 个 hex 字符 (8 bits)
        c = int(hex_str[i:i + 2], 16)
        # 高 6 位
        ret += b64map[(c >> 2) & 0x3F]
        # 低 2 位左移 4 位变成 6 位，然后查表
        ret += b64map[((c & 0x03) << 4) & 0x3F]

    # 补齐 '='
    while len(ret) % 4 != 0:
        ret += b64pad

    return ret