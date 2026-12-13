"""Compile only action inputs. From proofs/ run python3 acl2/model/w510b/plan.py."""
import csv
from pathlib import Path
from hashlib import sha256

index = Path("report/w1.8/witness-index.psv")
assert sha256(index.read_bytes()).hexdigest() == "0b535fa95fb8f232ca6a099f671713cfd8643bf8126e3256ac9ccbbc88f67429"
cases = list(csv.DictReader(index.open(), delimiter="|"))
assert len({r["key"] for r in cases}) == len(cases) == 178


def schedule(key, steps):
    goal, mode, *axis = key.split("/")
    f = ":fido2" if mode in ("platform", "managed") else ":opaque"
    target = "(wb-slot :home " + f + ")"
    other = "(wb-slot :other " + f + ")"
    initial = target if "ENROL" in steps or "first" in axis else "nil"
    variant = next((v for v in ("AUTO", "DOWN", "OTHER") if v in steps), "joint")
    actions = []
    time = 100
    serial = 0

    def put(op, opt="nil", q=target, delivery="nil", payload="nil"):
        actions.append(f"(list {q} :{op} {serial} {opt} {time} {delivery} {payload})")
        who, factor = q.rstrip(")").split()[1:]
        driver.append(",".join([who[1:], factor[1:], op, str(serial), opt.strip(':"'),
                                str(time), delivery.strip(":"), payload.strip('"')]))

    def start(q=target, option="nil", finish="open"):
        nonlocal serial
        serial += 1
        put("reserve", option, q)
        if finish:
            put(finish, option, q)

    def close():
        start(finish="close")

    def admin():
        close()
        close()
        put("unlock")

    def block():
        nonlocal time
        if f == ":opaque":
            admin()
            close()
            start(finish=None)
            time = 110
            put("timeout")
        else:
            put("block")

    def change(kind, cancel=False):
        nonlocal serial
        if kind == "update":
            start(option=":update")
        elif kind == "recover":
            block()
        serial += 1
        put("begin", ":" + kind)
        put("cancel" if cancel else "finalize", ":" + kind)

    def service(q=target, how="nil", private="nil", reply="nil"):
        if how in ("nil", ":deliver") and ("error" in axis or action == "ERROR"):
            how = ":error" if how == "nil" else ":deliver-error"
        put("public" if mode == "one" else "private", private, q, how, reply)

    if variant != "joint":
        # These policies differ from J-NEXT. Do not silently substitute it.
        return variant, "nil", []
    bit = '"B"' if "right" in axis else '"A"'
    response = "response" in axis or goal == "G3err"
    field = bit if "SELECT" in steps else (":fresh" if goal.startswith("G3") else "nil")
    req = "nil" if response else field
    resp = field if response else "nil"
    for action in steps.split():
        if action == "OPEN" or (action == "START" and mode != "one"):
            start()
        elif action == "PAIR":
            service(how=":hold")
            put("public", q="(wb-slot :sentinel :opaque)")
            service()
            service(how=":deliver")
        elif action in ("PUBLIC", "ONE", "REPLY", "FLOW", "ERROR", "DELAY"):
            service(target, ":delay" if action == "DELAY" else "nil", req, resp)
        elif action in ("UNKNOWN", "MISMATCH", "WRONGMODE"):
            put("wrong" if action == "WRONGMODE" else action.lower())
        elif action == "TRANSPORT":
            put("transport")
        elif action == "FREE":
            close()
        elif action == "ADMIN":
            admin()
        elif action == "ACCOUNT":
            admin()
            start(finish="decline")
            close()
        elif action == "BLOCK":
            block()
        elif action == "LASTOK":
            admin()
            close()
            start(finish="decline")
        elif action == "CANCELFIRST":
            close()
            start(finish=None)
            put("unlock")
            put("open")
        elif action == "FINISHFIRST":
            close()
            start(finish=None)
            put("open", delivery=":save-admin")
            time = 101
            put("unlock", delivery=":saved-admin")
        elif action in ("TOKEN", "EXPIRE"):
            start(finish=None)
            if action == "EXPIRE":
                time = 110
                put("timeout")
        elif action in ("ENROL", "UPDATE", "CHANGE", "RECOVER"):
            change("update" if action == "CHANGE" else action.lower())
        elif action == "ABANDON":
            change({"first":"enrol", "recovery":"recover", "update":"update"}[axis[0]], True)
        elif action == "DUAL":
            if mode != "one":
                start()
                serial = 0  # repeat the scoped run and session labels in c1
                start(other)
            service(how=":hold")
            service(other)
            service(how=":deliver")
        elif action == "REVOKE":
            put("revoke")
        elif action == "DISPLACE":
            start(finish="replace")
        elif action == "END":
            put("end")
        elif action == "FOLLOW":
            service()
        elif action in ("SELECT", "ERASE", "LATE1", "LATE2", "EFFECT", "SNAPSHOT",
                        "DEVICEVIEW", "START"):
            # External observers and effect fixtures are tracked separately.
            continue
        else:
            raise ValueError(action)
    return variant, initial, actions


with Path(__file__).with_name("plans.lisp").open("w") as out, \
        Path("lean/statements/replay510/inputs.psv").open("w") as inputs:
    print(';; Generated by plan.py from the pinned input index. No event rows.\n(in-package "ACL2")', file=out)
    print('(include-book "run")\n(defconst *wb-cases*\n  (list', file=out)
    for row in cases:
        key = row["key"]
        driver = []
        v, skip, steps = schedule(key, row["steps"])
        print(key, v, ";".join(driver), sep="|", file=inputs)
        todo = "(list\n      " + "\n      ".join(steps) + ")" if steps else "nil"
        seed = key.replace("/right", "/left")
        print(f'   (list "{key}" :{v.lower()} {skip} {todo} "{seed}")', file=out)
    print("  ))", file=out)
    print("(defconst *wb-pairs*\n  '(", file=out)
    for row in cases:
        key = row["key"]
        if key.endswith("/left"):
            other = key.removesuffix("/left") + "/right"
            print(f'    ("{key}" "{other}")', file=out)
    print("  ))", file=out)
