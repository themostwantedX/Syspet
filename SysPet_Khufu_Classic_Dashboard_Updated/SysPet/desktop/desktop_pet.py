#!/usr/bin/env python3
import json
import tkinter as tk
from urllib.request import urlopen
from urllib.error import URLError

API = "http://127.0.0.1:8000/api/status"
FACES = {
    "Happy": ("(^_^)", "✦"),
    "Tired": ("(=_=)", "z"),
    "Hungry": ("(o_o)", "…"),
    "Feverish": ("(>_<)", "♨"),
    "Scared": ("(O_O)", "!"),
    "Worried": ("(._.)", "?"),
    "Sleeping": ("(-_-)", "zZ"),
}

class DesktopPet:
    def __init__(self):
        self.root = tk.Tk()
        self.root.title("Khufu Desktop Pet")
        self.root.overrideredirect(True)
        self.root.attributes("-topmost", True)
        self.root.configure(bg="#1d1713")
        self.root.geometry("300x225+40+70")
        self.drag = None
        self.mood = tk.StringVar(value="Connecting...")
        self.face = tk.StringVar(value="(^_^)")
        self.effect = tk.StringVar(value="✦")
        self.reason = tk.StringVar(value="Waiting for SysPet")
        self.stats = tk.StringVar(value="CPU --%  |  RAM --%\nDISK --%  |  LOAD --")
        outer = tk.Frame(self.root, bg="#1d1713", highlightbackground="#b98518", highlightthickness=2)
        outer.pack(fill="both", expand=True)
        bar = tk.Frame(outer, bg="#1d1713")
        bar.pack(fill="x", padx=10, pady=(7, 0))
        tk.Label(bar, text="KHUFU  ·  SYSPET", bg="#1d1713", fg="#e4b94f", font=("Arial", 10, "bold")).pack(side="left")
        tk.Button(bar, text="×", command=self.root.destroy, bg="#1d1713", fg="#e4b94f", bd=0, activebackground="#49351b", font=("Arial", 15, "bold")).pack(side="right")
        tk.Label(outer, textvariable=self.face, bg="#1d1713", fg="#e4b94f", font=("Consolas", 37, "bold")).pack(pady=(8, 0))
        tk.Label(outer, textvariable=self.effect, bg="#1d1713", fg="#e4b94f", font=("Arial", 14, "bold")).pack()
        tk.Label(outer, textvariable=self.mood, bg="#1d1713", fg="#e4b94f", font=("Arial", 13, "bold")).pack(pady=(2, 0))
        tk.Label(outer, textvariable=self.reason, bg="#1d1713", fg="#eee2ce", wraplength=265, justify="center", font=("Arial", 9)).pack(padx=10, pady=5)
        tk.Label(outer, textvariable=self.stats, bg="#29221d", fg="#f1e6d2", justify="center", font=("Consolas", 9), padx=10, pady=7).pack(fill="x", padx=10, pady=(2, 8))
        for widget in (outer, bar):
            widget.bind("<ButtonPress-1>", self.start_drag)
            widget.bind("<B1-Motion>", self.drag_window)
        self.poll()
        self.root.mainloop()

    def start_drag(self, event):
        self.drag = (event.x_root - self.root.winfo_x(), event.y_root - self.root.winfo_y())

    def drag_window(self, event):
        if self.drag:
            self.root.geometry(f"+{event.x_root-self.drag[0]}+{event.y_root-self.drag[1]}")

    def poll(self):
        try:
            with urlopen(API, timeout=1.5) as response:
                data = json.loads(response.read().decode("utf-8"))
            mood = data.get("mood", "Happy")
            face, effect = FACES.get(mood, FACES["Happy"])
            latest = data.get("latest") or {}
            self.face.set(face)
            self.effect.set(effect)
            self.mood.set(mood)
            self.reason.set(data.get("reason") or "All systems normal")
            self.stats.set(f"CPU {latest.get('cpu_percent', '--')}%  |  RAM {latest.get('ram_percent', '--')}%\nDISK {latest.get('disk_percent', '--')}%  |  LOAD {latest.get('load1', '--')}")
        except (URLError, TimeoutError, ValueError, OSError):
            self.mood.set("Offline")
            self.reason.set("Start SysPet to reconnect.")
        self.root.after(3000, self.poll)

if __name__ == "__main__":
    DesktopPet()
