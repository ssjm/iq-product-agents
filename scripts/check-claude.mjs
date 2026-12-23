// Match Paperclip's local installation probe without starting a model session.
import {verifyQualifiedAcpxInstallation} from "/app/server/dist/vendor/paperclip-runner/drivers/acpx/installation-integrity.js";
import {resolveQualifiedAcpxProfile} from "/app/server/dist/vendor/paperclip-runner/drivers/acpx/qualified-profiles.js";
const installation = await verifyQualifiedAcpxInstallation(resolveQualifiedAcpxProfile("claude", "default"));
const lease = await installation.openCommand();
await lease.close();
console.log("Claude ACPX installation OK");
