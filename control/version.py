Import("env")
import os

version = os.environ.get("FW_VERSION") or "dev"
env.Append(CPPDEFINES=[("FW_VERSION", '\\"%s\\"' % version)])
print("Versión de firmware:", version)
