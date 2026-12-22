#!/usr/bin/env python3
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
from pathlib import Path
from urllib.parse import urlparse
import csv, json, time, os, html, socket
ROOT = Path(__file__).resolve().parents[1]
WEB, DATA = ROOT / "web", ROOT / "data"
HOST = os.environ.get("SYSPET_HOST", "127.0.0.1")
PORT = int(os.environ.get("SYSPET_PORT", "8000"))
MOODS = {"Happy", "Tired", "Hungry", "Feverish", "Scared", "Worried", "Sleeping"}

def read_csv(path):
    if not path.exists(): return []
    try:
        with path.open(newline="", encoding="utf-8") as f: return list(csv.DictReader(f))
    except (OSError, csv.Error): return []

def rows(): return read_csv(DATA / "history.csv")
def alerts():
    path=DATA/"alerts.log"; out=[]
    if not path.exists(): return out
    for line in path.read_text(errors="replace").splitlines()[-200:]:
        p=line.split("|",2)
        if len(p)==3:
            try: out.append({"timestamp":int(p[0]),"type":p[1],"message":p[2]})
            except ValueError: continue
    return out

def prediction():
    p=DATA/"prediction.txt"
    if not p.exists(): return {"mood":"Warming up","reason":"Collecting measurements.","detail":""}
    parts=p.read_text(errors="replace").strip().split("|",2)
    mood=parts[0] if parts else "Warming up"
    if mood not in {"Stable","Worried","Warming up"}: mood="Warming up"
    return {"mood":mood,"reason":parts[1] if len(parts)>1 else "Collecting measurements.","detail":parts[2] if len(parts)>2 else ""}

def number(row,key):
    try: return float(row.get(key) or 0)
    except (TypeError,ValueError): return 0.0

class Handler(SimpleHTTPRequestHandler):
    def __init__(self,*args,**kwargs): super().__init__(*args,directory=str(WEB),**kwargs)
    def log_message(self,fmt,*args): print("[web] "+fmt%args)
    def do_GET(self):
        path=urlparse(self.path).path
        if path=="/api/health": return self.send_json({"ok":True,"host":socket.gethostname(),"time":int(time.time())})
        if path=="/api/status":
            data=rows(); latest=data[-1] if data else {}; all_alerts=alerts(); now=int(time.time())
            recent=[x for x in all_alerts if now-x["timestamp"]<=120]
            pred=prediction(); mood=latest.get("mood","Happy"); reason=latest.get("reason","Waiting for first measurement.")
            security_24h=[x for x in all_alerts if now-x["timestamp"]<=86400]
            security_counts={kind:sum(1 for x in security_24h if x["type"].upper()==kind) for kind in ("LOGIN","PORT","PROCESS","INTEGRITY")}
            security_summary={"level":"ALERT" if security_24h else "CLEAR","total24h":len(security_24h),"recent2m":len(recent),"counts":security_counts,"latest":security_24h[-1] if security_24h else None}
            if recent: mood="Scared"; reason=recent[-1]["message"]
            elif pred["mood"]=="Worried": mood="Worried"; reason=pred["reason"]
            if mood not in MOODS: mood="Happy"
            week=[r for r in data if 0 <= now-int(number(r,"timestamp")) <= 7*86400]
            team=read_csv(DATA/"team_history.csv")
            latest_by_host={}
            for sample in team:
                host=sample.get("host") or "unknown"
                if host not in latest_by_host or number(sample,"timestamp")>number(latest_by_host[host],"timestamp"):
                    latest_by_host[host]=sample
            hosts=set(latest_by_host)
            team_avg={k:(round(sum(number(r,k) for r in latest_by_host.values())/len(latest_by_host),1) if latest_by_host else None) for k in ("cpu_percent","ram_percent","disk_percent")}
            # The streak begins at the latest fever sample, or at the first sample if none occurred.
            fever=[int(number(r,"timestamp")) for r in data if r.get("mood")=="Feverish"]
            first=int(number(data[0],"timestamp")) if data else 0
            streak_start=max(fever) if fever else first
            sample_age=max(0,now-int(number(latest,"timestamp"))) if latest else None
            achievement=bool(data and sample_age is not None and sample_age <= 15 and now-streak_start>=86400)
            payload={"latest":latest,"mood":mood,"reason":reason,"prediction":pred,"alerts":list(reversed(all_alerts[-5:])),
              "history":data[-120:],"weekHistory":week,"teamStats":{"machines":len(hosts),"hosts":sorted(hosts),"averages":team_avg,"samples":len(team)},
              "achievement":achievement,"sampleCount":len(data),"lastSampleAge":sample_age,"security":security_summary}
            return self.send_json(payload)
        if path=="/api/report":
            cutoff=int(time.time())-3600; recent=[r for r in rows() if int(number(r,"timestamp"))>=cutoff]
            body=self.make_report(recent); self.send_response(200); self.send_header("Content-Type","text/html; charset=utf-8"); self.send_header("Cache-Control","no-store"); self.end_headers(); self.wfile.write(body.encode()); return
        if path=="/": self.path="/index.html"
        return super().do_GET()
    def send_json(self,obj):
        raw=json.dumps(obj,ensure_ascii=False).encode(); self.send_response(200); self.send_header("Content-Type","application/json; charset=utf-8"); self.send_header("Cache-Control","no-store"); self.send_header("X-Content-Type-Options","nosniff"); self.end_headers(); self.wfile.write(raw)
    def make_report(self,data):
        esc=html.escape
        if data:
            def avg(k): return sum(number(r,k) for r in data)/len(data)
            stats=f"<div class='stats'><b>{len(data)}</b> samples <b>{avg('cpu_percent'):.1f}%</b> avg CPU <b>{avg('ram_percent'):.1f}%</b> avg RAM <b>{avg('disk_percent'):.1f}%</b> avg disk</div>"
            rows_html="".join("<tr>"+"".join(f"<td>{esc(str(r.get(k,'')))}</td>" for k in ("datetime","cpu_percent","ram_percent","disk_percent","mood","reason"))+"</tr>" for r in data[-150:])
            points=" ".join(f"{i*600/(max(1,len(data)-1)):.1f},{100-number(r,'cpu_percent'):.1f}" for i,r in enumerate(data))
            chart=f"<svg viewBox='0 0 600 110' role='img' aria-label='CPU trend'><polyline fill='none' stroke='#087f6b' stroke-width='3' points='{points}'/></svg>"
        else: stats="<p>No measurements recorded in the last hour yet.</p>"; rows_html=""; chart=""
        return f"""<!doctype html><html lang='en'><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'><title>SysPet · Last-hour report</title>
        <style>body{{font:15px system-ui;background:#f2f7f6;color:#17324d;margin:0;padding:28px}}main{{max-width:1100px;margin:auto;background:white;padding:28px;border-radius:18px}}h1{{color:#087f6b}}.stats{{display:flex;gap:22px;flex-wrap:wrap;padding:16px;background:#edf7f3;border-radius:12px}}svg{{width:100%;height:150px;background:#fbfdfc}}table{{border-collapse:collapse;width:100%;font-size:13px}}td,th{{padding:9px;border-bottom:1px solid #ddd;text-align:left}}th{{background:#10345b;color:white}}.tablewrap{{overflow:auto}}</style>
        <main><h1>SysPet · Last-hour report</h1><p>Generated {time.strftime('%Y-%m-%d %H:%M:%S')}</p>{stats}<h2>CPU trend</h2>{chart}<h2>Measurements</h2><div class='tablewrap'><table><thead><tr><th>Time</th><th>CPU %</th><th>RAM %</th><th>Disk %</th><th>Mood</th><th>Reason</th></tr></thead><tbody>{rows_html}</tbody></table></div></main></html>"""

if __name__=="__main__":
    print(f"SysPet dashboard: http://{HOST}:{PORT}",flush=True)
    class SysPetHTTPServer(ThreadingHTTPServer):
        daemon_threads = True
        allow_reuse_address = True
    SysPetHTTPServer((HOST,PORT),Handler).serve_forever()
