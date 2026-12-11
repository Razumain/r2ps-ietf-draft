# R2PS security goals and threat model

Status: started under W1.2 (2026-12-11). This file will hold the threat model, the event vocabulary (W1.3), the precise goal statements (W1.4), traceability (W1.5), the eIDAS mapping (W1.6) and the sanity tests (W1.7). So far only the decided threat-model points below are in.

## Threat model

### Assumptions

**A1, online-guess limit (gap 2, decided by Peter on 2026-12-11).** The limit on failed second-factor attempts is WSCA policy, not a protocol requirement.
- The server allows at most N failed attempts per registered credential between resets.
- Recommended: N = 3. The counter resets only after a successful login, with no time-window reset and no administrator reset.
- The proofs take N and the reset rule as parameters, and the recommended values as the reference configuration.

### Consequences of A1 under the recommended configuration

**TM-1, recovery goes through registration.** A locked credential can only be recovered by a new `2fa_registration` with out-of-band authorization, for example an OTP. The registration path is therefore also the recovery path, and its security (G7, and the strength of the out-of-band authorization) matters as much as the login's.

**TM-2, the guess bound is per reset.** Only a party that can produce CSK-signed 1FA requests can make a failed attempt: the device holder, or malware on the device.
- **Stolen device, no factor.** The attacker never logs in successfully, so the counter never resets. It gets at most N guesses for the whole life of that credential, which ends with re-registration.
- **Malware alongside the real user.** The malware gets up to N failed guesses between each pair of the user's successful logins, so over time it gets at most N × (number of successful user logins + 1). This is noted but not treated in the proofs.
  - It is easy to detect: failed attempts reset only on success, so the server sees them, and using all N locks the user out.
  - How to respond is a policy choice, for example telling the user about failed attempts at their next login, alerting, or lowering N.
  - G5 states the bound with the number of resets as a parameter. It does not add a protocol rule.

**TM-3, lockout is a denial-of-service lever.** Anyone who can produce CSK-signed requests can lock the user out with N wrong guesses. A network attacker without the device keys cannot, provided the server counts an attempt only when the request verifies under that client's CSK. That rule is stated as an assumption until the spec says so. This is an accepted availability risk; denial of service is out of scope for the security goals.
