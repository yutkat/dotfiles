// srt's bwrap --new-session detaches nvim from the terminal, so the kernel's
// SIGWINCH stops at srt; forward it to the sandboxed descendants.
// Remove once https://github.com/anthropics/sandbox-runtime/issues/642 is fixed.
import { readFileSync } from "node:fs";

function forward(pid) {
	let children;
	try {
		children = readFileSync(`/proc/${pid}/task/${pid}/children`, "utf8").split(" ").filter(Boolean);
	} catch {
		return; // exited meanwhile
	}
	for (const child of children) {
		try {
			process.kill(Number(child), "SIGWINCH");
		} catch {}
		forward(child);
	}
}

process.on("SIGWINCH", () => forward(process.pid));
