#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
LeNet FPGA 图像发送工具

当前 FPGA 硬件接收的是：
    32 x 32 灰度图，共 1024 字节
    TCP: IMG\\n + 1024 字节
    然后: RUN\\n
    返回: CLASS=x

板子内部会自己做：
    反色 -> 量化

所以 PC 端只负责：
    选图 -> 转灰度 -> 缩放到 32x32
"""

import argparse
import re
import socket
import sys
import threading
from pathlib import Path


import time
try:
    from PIL import Image, ImageOps, ImageTk
except ImportError:
    print("缺少 Pillow，请先安装：")
    print(r"C:\A-User-Tool\MiniConda\MiniConda\envs\hdl\python.exe -m pip install pillow")
    sys.exit(1)

import tkinter as tk
from tkinter import filedialog, messagebox, ttk


IMG_W = 32
IMG_H = 32
IMG_BYTES = IMG_W * IMG_H

DEFAULT_IP = "192.168.1.10"
DEFAULT_PORT = 7


def preprocess_image(path, invert=False):
    """读取图片，转灰度，中心裁剪成正方形，再缩放到 32x32。"""
    img = Image.open(path).convert("L")
    img = ImageOps.fit(
        img,
        (IMG_W, IMG_H),
        method=Image.Resampling.LANCZOS,
    )
    if invert:
        img = ImageOps.invert(img)
    return img


def image_to_payload(img):
    """32x32 灰度图 -> 1024 字节，按行从上到下、从左到右。"""
    if img.size != (IMG_W, IMG_H):
        raise ValueError("图片尺寸必须是 32x32")
    return img.tobytes()


def recv_line(sock, timeout=10.0):
    """接收一行 ASCII 响应。"""
    sock.settimeout(timeout)
    data = b""
    while b"\n" not in data:
        try:
            chunk = sock.recv(4096)
        except socket.timeout:
            break
        if not chunk:
            break
        data += chunk

    line, _, _ = data.partition(b"\n")
    return line.decode("ascii", "replace").strip()


def send_and_run(img, ip, port, timeout=10.0, log=print):
    """
    发送图像并启动一次 LeNet。

    返回:
        {
            "img_response": "IMG_OK sum=0x...",
            "run_response": "CLASS=7",
            "class_id": 7,
        }
    """
    t_start = time.perf_counter()
    payload = image_to_payload(img)
    if len(payload) != IMG_BYTES:
        raise RuntimeError(f"图像数据长度错误: {len(payload)}")

    log(f"连接 {ip}:{port} 发送图像 ...")

    # 1. 发送图像
    with socket.create_connection((ip, port), timeout=timeout) as sock:
        sock.sendall(b"IMG\n" + payload)
        img_response = recv_line(sock, timeout)

    t_img = time.perf_counter()
    log(f"IMG 响应: {img_response} (耗时: {t_img - t_start:.2f} 秒)")
    if not img_response.startswith("IMG_OK"):
        raise RuntimeError(f"图像发送失败: {img_response or '无响应'}")

    # 2. 启动 LeNet
    log("发送 RUN ...")
    with socket.create_connection((ip, port), timeout=timeout) as sock:
        sock.sendall(b"RUN\n")
        run_response = recv_line(sock, timeout)

    log(f"RUN 响应: {run_response}")

    match = re.search(r"CLASS\s*=\s*(\d+)", run_response)
    if not match:
        raise RuntimeError(f"没有收到 CLASS 结果: {run_response or '无响应'}")

    class_id = int(match.group(1))
    if not 0 <= class_id <= 9:
        raise RuntimeError(f"CLASS 超出 0..9: {class_id}")
    t_end = time.perf_counter()
    elapsed_total = t_end - t_start
    elapsed_img = t_img - t_start
    elapsed_run = t_end - t_img
    log(f"耗时：图像上传 {elapsed_img*1000:.1f} ms，"
        f"推理 {elapsed_run*1000:.1f} ms，"
        f"总计 {elapsed_total*1000:.1f} ms")
    return {
        "img_response": img_response,
        "run_response": run_response,
        "class_id": class_id,
        "elapsed_img": elapsed_img,
        "elapsed_run": elapsed_run,
        "elapsed_total": elapsed_total,
    }


class LeNetGui:
    def __init__(self, root):
        self.root = root
        self.root.title("LeNet FPGA 图像识别")
        self.root.geometry("820x650")
        self.root.minsize(760, 600)

        self.source_img = None
        self.processed_img = None
        self.photo_original = None
        self.photo_processed = None
        self.selected_path = None

        self._build_ui()

    def _build_ui(self):
        main = ttk.Frame(self.root, padding=12)
        main.pack(fill="both", expand=True)

        # ---------- 文件选择 ----------
        file_frame = ttk.LabelFrame(main, text="1. 选择图片", padding=8)
        file_frame.pack(fill="x")

        self.path_var = tk.StringVar()
        path_entry = ttk.Entry(file_frame, textvariable=self.path_var, state="readonly")
        path_entry.pack(side="left", fill="x", expand=True, padx=(0, 8))

        ttk.Button(file_frame, text="浏览...", command=self.choose_image).pack(side="right")

        # ---------- 预览 ----------
        preview_frame = ttk.Frame(main)
        preview_frame.pack(fill="both", expand=True, pady=10)

        left = ttk.LabelFrame(preview_frame, text="原图预览", padding=8)
        left.pack(side="left", fill="both", expand=True, padx=(0, 6))

        right = ttk.LabelFrame(preview_frame, text="发送到板子的 32x32 灰度图", padding=8)
        right.pack(side="right", fill="both", expand=True, padx=(6, 0))

        self.original_label = tk.Label(left, text="尚未选择图片", bg="#202020", fg="white")
        self.original_label.pack(fill="both", expand=True)

        self.processed_label = tk.Label(right, text="尚未选择图片", bg="#202020", fg="white")
        self.processed_label.pack(fill="both", expand=True)

        # ---------- 参数 ----------
        settings = ttk.LabelFrame(main, text="2. 连接参数", padding=8)
        settings.pack(fill="x")

        ttk.Label(settings, text="板子 IP：").pack(side="left")
        self.ip_var = tk.StringVar(value=DEFAULT_IP)
        ttk.Entry(settings, textvariable=self.ip_var, width=18).pack(side="left", padx=(0, 16))

        ttk.Label(settings, text="端口：").pack(side="left")
        self.port_var = tk.StringVar(value=str(DEFAULT_PORT))
        ttk.Entry(settings, textvariable=self.port_var, width=8).pack(side="left", padx=(0, 16))

        self.invert_var = tk.BooleanVar(value=False)
        ttk.Checkbutton(
            settings,
            text="发送前反色（普通白底黑字图片勾选）",
            variable=self.invert_var,
            command=self.update_processed_preview,
        ).pack(side="left")

        # ---------- 发送按钮 ----------
        action_frame = ttk.Frame(main)
        action_frame.pack(fill="x", pady=10)

        self.send_button = ttk.Button(
            action_frame,
            text="发送并识别",
            command=self.start_send,
        )
        self.send_button.pack(side="left")

        self.result_var = tk.StringVar(value="识别结果：--")
        ttk.Label(
            action_frame,
            textvariable=self.result_var,
            font=("Microsoft YaHei", 18, "bold"),
        ).pack(side="left", padx=20)

        # ---------- 日志 ----------
        log_frame = ttk.LabelFrame(main, text="运行日志", padding=8)
        log_frame.pack(fill="both", expand=True)

        self.log_text = tk.Text(log_frame, height=7, wrap="word")
        self.log_text.pack(side="left", fill="both", expand=True)

        scrollbar = ttk.Scrollbar(log_frame, command=self.log_text.yview)
        scrollbar.pack(side="right", fill="y")
        self.log_text.config(yscrollcommand=scrollbar.set)

        self.append_log("提示：当前硬件接收 32x32 灰度图，共 1024 字节。")
        self.append_log("普通白底黑字图片，建议勾选“发送前反色”。")

    def append_log(self, text):
        
        ts = time.strftime("%H:%M:%S")
        self.log_text.insert("end", f"[{ts}] {text}\n")
        self.log_text.see("end")

    def choose_image(self):
        path = filedialog.askopenfilename(
            title="选择图片",
            filetypes=[
                ("图片文件", "*.png *.jpg *.jpeg *.bmp *.gif *.tif *.tiff *.webp"),
                ("所有文件", "*.*"),
            ],
        )
        if not path:
            return

        try:
            img = Image.open(path).convert("L")
        except Exception as exc:
            messagebox.showerror("打开图片失败", str(exc))
            return

        self.selected_path = path
        self.source_img = img
        self.path_var.set(path)
        self.result_var.set("识别结果：--")
        self.append_log(f"已选择：{path}")
        self.update_original_preview()
        self.update_processed_preview()

    def update_original_preview(self):
        if self.source_img is None:
            return

        preview = ImageOps.contain(
            self.source_img,
            (300, 300),
            method=Image.Resampling.LANCZOS,
        )
        self.photo_original = ImageTk.PhotoImage(preview)
        self.original_label.config(image=self.photo_original, text="")

    def update_processed_preview(self):
        if self.source_img is None:
            return

        try:
            self.processed_img = preprocess_image(
                self.selected_path,
                invert=self.invert_var.get(),
            )
        except Exception as exc:
            messagebox.showerror("预处理失败", str(exc))
            return

        # 放大显示，保持像素块
        preview = self.processed_img.resize(
            (300, 300),
            resample=Image.Resampling.NEAREST,
        )
        self.photo_processed = ImageTk.PhotoImage(preview)
        self.processed_label.config(image=self.photo_processed, text="")
        self.append_log(
            "预处理：32x32 灰度，发送前反色 = "
            + ("开" if self.invert_var.get() else "关")
        )

    def start_send(self):
        if self.source_img is None or self.processed_img is None:
            messagebox.showwarning("还没有图片", "请先选择一张图片。")
            return

        ip = self.ip_var.get().strip()
        if not ip:
            messagebox.showwarning("IP 为空", "请输入板子 IP。")
            return

        try:
            port = int(self.port_var.get().strip())
            if not 1 <= port <= 65535:
                raise ValueError
        except ValueError:
            messagebox.showwarning("端口错误", "端口必须是 1..65535。")
            return

        self.send_button.config(state="disabled")
        self.result_var.set("识别结果：发送中...")
        self.append_log("-" * 50)

        worker = threading.Thread(
            target=self._send_worker,
            args=(self.processed_img.copy(), ip, port),
            daemon=True,
        )
        worker.start()

    def _send_worker(self, img, ip, port):
        try:
            result = send_and_run(
                img,
                ip,
                port,
                log=lambda msg: self.root.after(0, self.append_log, msg),
            )
            self.root.after(0, self._show_success, result)
        except Exception as exc:
            self.root.after(0, self._show_error, str(exc))

    def _show_success(self, result):
        self.send_button.config(state="normal")
        class_id = result["class_id"]
        self.result_var.set(f"识别结果：{class_id}")
        self.append_log(f"成功：CLASS = {class_id}")
        self.append_log(f"图像响应：{result['img_response']}")
        self.append_log(
            f"耗时：上传 {result['elapsed_img']*1000:.1f} ms，"
            f"推理 {result['elapsed_run']*1000:.1f} ms，"
            f"总计 {result['elapsed_total']*1000:.1f} ms"
        )

    def _show_error(self, error):
        self.send_button.config(state="normal")
        self.result_var.set("识别结果：失败")
        self.append_log(f"错误：{error}")
        messagebox.showerror("发送失败", error)


def main():
    parser = argparse.ArgumentParser(description="LeNet FPGA 图像发送工具")
    parser.add_argument("--send", metavar="IMAGE", help="命令行模式：发送图片后退出")
    parser.add_argument("--ip", default=DEFAULT_IP, help="板子 IP")
    parser.add_argument("--port", type=int, default=DEFAULT_PORT, help="TCP 端口")
    parser.add_argument("--invert", action="store_true", help="发送前反色")
    args = parser.parse_args()

    if args.send:
        img = preprocess_image(args.send, invert=args.invert)
        result = send_and_run(img, args.ip, args.port)
        print(f"IMG: {result['img_response']}")
        print(f"RUN: {result['run_response']}")
        print(f"CLASS = {result['class_id']}")
        print(
            f"耗时: 上传 {result['elapsed_img']*1000:.1f} ms, "
            f"推理 {result['elapsed_run']*1000:.1f} ms, "
            f"总计 {result['elapsed_total']*1000:.1f} ms"
        )
        return

    root = tk.Tk()
    LeNetGui(root)
    root.mainloop()


if __name__ == "__main__":
    main()
