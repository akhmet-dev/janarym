import subprocess
import sys
import os
from pathlib import Path
PROJECT_ROOT = Path(__file__).parent.parent.parent
def run_deploy(target):
    targets = {"mobile": {"path": "mobile", "cmd": "xcodebuild"}, "firmware": {"path": "firmware", "cmd": "pio run -t upload"}, "backend": {"path": "backend", "cmd": "firebase deploy"}}
    if target not in targets: sys.exit(1)
    config = targets[target]
    os.chdir(PROJECT_ROOT / config["path"])
    subprocess.run(config["cmd"], shell=True, check=True)
if __name__ == "__main__":
    run_deploy(sys.argv[1])
