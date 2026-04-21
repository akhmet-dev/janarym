import subprocess
import sys
def check_command(cmd):
    try:
        subprocess.run(cmd, shell=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
        return True
    except: return False
checks = {"Xcode": "xcodebuild -version", "PlatformIO": "pio --version", "Firebase CLI": "firebase --version"}
print("🔍 Checking environment dependencies...")
failed = False
for name, cmd in checks.items():
    if check_command(cmd): print(f"✅ {name} is installed.")
    else: print(f"❌ {name} is NOT installed."); failed = True
if failed:
    print("\nError: Missing dependencies.")
    sys.exit(1)
else:
    print("\nAll dependencies met.")
    sys.exit(0)
