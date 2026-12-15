import csv
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from http.client import HTTPConnection


def request():
    stamp = datetime.now(timezone.utc).isoformat(timespec="milliseconds")
    conn = HTTPConnection("hello", 80, timeout=1)
    version = pod = "-"
    try:
        conn.request("GET", "/")
        response = conn.getresponse()
        status = str(response.status)
        if response.status == 200:
            greeting, version, pod = response.read().decode().split()
            if greeting != "hello":
                status = "invalid_body"
        elif response.status >= 500:
            status = "5xx-" + status
    except TimeoutError:
        status = "timeout"
    except ConnectionRefusedError:
        status = "refused"
    except Exception as error:
        status = type(error).__name__
    finally:
        conn.close()
    return stamp, status, version, pod


writer = csv.writer(sys.stdout, lineterminator="\n")
writer.writerow(["utc", "status", "version", "pod"])
with ThreadPoolExecutor(max_workers=24) as pool:
    start = time.monotonic()
    jobs = []
    for i in range(int(sys.argv[1]) * 15):
        time.sleep(max(0, start + i / 15 - time.monotonic()))
        jobs.append(pool.submit(request))
        while jobs and jobs[0].done():
            writer.writerow(jobs.pop(0).result())
    for job in jobs:
        writer.writerow(job.result())
