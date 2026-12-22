import { type FSWatcher, readFileSync, watch } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";
import { Plugin } from "@opencode/plugin/tui";
import { createSignal, Show } from "solid-js";

const DIR = join(homedir(), ".midway");
const FILE = "cookie";
const HOST = "midway-auth.amazon.com";

const SECOND = 1000;
const MINUTE = 60 * SECOND;
const HOUR = 60 * MINUTE;

const TICK_MS = 30 * SECOND;
const DEBOUNCE_MS = 150;
const WATCH_RETRY_MS = 60 * SECOND;

type Level = "ok" | "notice" | "warning" | "critical" | "expired";

const RANK: Record<Level, number> = {
	ok: 0,
	notice: 0,
	warning: 1,
	critical: 2,
	expired: 3,
};

function readExpiry(): number | undefined {
	let text: string;
	try {
		text = readFileSync(join(DIR, FILE), "utf8");
	} catch {
		return undefined;
	}

	for (const raw of text.split("\n")) {
		const line = raw.startsWith("#HttpOnly_")
			? raw.slice("#HttpOnly_".length)
			: raw;
		if (line.startsWith("#")) continue;

		const fields = line.split("\t");
		if (fields.length < 7) continue;

		const [domain, , , , expires, name] = fields;
		if (name !== "session" || domain.replace(/^\./, "") !== HOST) continue;

		const seconds = Number(expires);
		if (Number.isFinite(seconds) && seconds > 0) return seconds * SECOND;
	}

	return undefined;
}

function levelOf(remaining: number): Level {
	if (remaining <= 0) return "expired";
	if (remaining <= 15 * MINUTE) return "critical";
	if (remaining <= HOUR) return "warning";
	if (remaining <= 4 * HOUR) return "notice";
	return "ok";
}

function format(remaining: number): string {
	if (remaining <= 0) return "expired";
	const minutes = Math.floor(remaining / MINUTE);

	if (minutes < 1) return "<1m";
	const hours = Math.floor(minutes / 60);

	if (hours === 0) return `${minutes}m`;
	return `${hours}h ${String(minutes % 60).padStart(2, "0")}m`;
}

export default Plugin.define({
	id: "mwinit",
	setup(context) {
		const [expiry, setExpiry] = createSignal<number | undefined>(readExpiry());
		const [now, setNow] = createSignal(Date.now());

		let notified = 0;
		let ticker: ReturnType<typeof setInterval> | undefined;
		let debounce: ReturnType<typeof setTimeout> | undefined;
		let retry: ReturnType<typeof setTimeout> | undefined;
		let watcher: FSWatcher | undefined;
		let disposed = false;

		const remaining = () => {
			const at = expiry();
			return at === undefined ? undefined : at - now();
		};

		const notify = (level: Level) => {
			if (level === "warning") {
				context.ui.toast.show({
					title: "Midway session",
					message: "Expires in under 1 hour. Run mwinit to refresh.",
					variant: "warning",
					duration: 10_000,
				});
			} else if (level === "critical") {
				context.ui.toast.show({
					title: "Midway session",
					message: "Expires in under 15 minutes. Run mwinit now.",
					variant: "error",
					duration: 15_000,
				});
			} else if (level === "expired") {
				context.ui.toast.show({
					title: "Midway session expired",
					message: "Run mwinit to restore Bedrock access.",
					variant: "error",
					duration: 20_000,
				});
			}
		};

		const check = () => {
			const left = remaining();
			if (left === undefined) return;

			const level = levelOf(left);
			if (RANK[level] > notified) {
				notified = RANK[level];
				notify(level);
			}
		};

		const syncTicker = () => {
			if (expiry() !== undefined && !ticker) {
				ticker = setInterval(() => {
					setNow(Date.now());
					check();
				}, TICK_MS);
			} else if (expiry() === undefined && ticker) {
				clearInterval(ticker);
				ticker = undefined;
			}
		};

		const reload = () => {
			const next = readExpiry();
			if (next === expiry()) return;

			notified = 0;
			setNow(Date.now());
			setExpiry(next);
			syncTicker();
			check();
		};

		const startWatching = () => {
			if (disposed) return;
			try {
				watcher = watch(DIR, (_event, filename) => {
					if (filename && filename !== FILE) return;
					clearTimeout(debounce);
					debounce = setTimeout(reload, DEBOUNCE_MS);
				});
				watcher.on("error", () => {
					watcher?.close();
					watcher = undefined;
					retry = setTimeout(startWatching, WATCH_RETRY_MS);
				});
				reload();
			} catch {
				retry = setTimeout(startWatching, WATCH_RETRY_MS);
			}
		};

		syncTicker();
		check();
		startWatching();

		const Status = () => {
			const left = () => remaining();
			const color = () => {
				const feedback = context.theme.text.feedback;
				switch (levelOf(left() ?? Infinity)) {
					case "ok":
						return context.theme.text.muted;
					case "notice":
						return context.theme.text.base;
					case "warning":
						return feedback.warning.base;
					default:
						return feedback.error.base;
				}
			};
			return (
				<Show when={left() !== undefined}>
					<text fg={color()}>{`midway: ${format(left()!)}`}</text>
				</Show>
			);
		};

		const stopHome = context.ui.slot({
			append: "home.footer.status",
			render: () => <Status />,
		});
		const stopPrompt = context.ui.slot({
			append: "prompt.footer.status",
			render: () => <Status />,
		});

		return () => {
			disposed = true;
			clearInterval(ticker);
			clearTimeout(debounce);
			clearTimeout(retry);
			watcher?.close();
			stopHome?.();
			stopPrompt?.();
		};
	},
});
