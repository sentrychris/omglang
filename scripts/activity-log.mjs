#!/usr/bin/env node
// Append-only UTF-8 JSONL activity logger for Agent Dashboard.
// Usage:
//   node scripts/activity-log.mjs status --task OMG-1 --status in_progress --from coordinator --text "..."
//   node scripts/activity-log.mjs assign --task OMG-1 --from coordinator --to ffi-callbacks-engineer --text "..."
//   node scripts/activity-log.mjs message --from ffi-callbacks-engineer --to coordinator --task OMG-1 --text "..."
//   node scripts/activity-log.mjs check --check ffi-suite --task OMG-1 --status completed --from qa-verifier --text "..."
//   node scripts/activity-log.mjs retire-check --check old-check --task OMG-1 --from coordinator --text "..."
//   node scripts/activity-log.mjs tool --from coordinator --text "..." [--task OMG-1] [--to subagent-id]
//   node scripts/activity-log.mjs error --from coordinator --text "..." [--task OMG-1]

import { randomBytes } from 'node:crypto';
import { appendFileSync, mkdirSync, readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const REPO_ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const DEFAULT_DIR = process.env.OMG_ACTIVITY_DIR || join(REPO_ROOT, 'agent-activity');
const DEFAULT_PROJECT = process.env.OMG_ACTIVITY_PROJECT || 'omglang';
const DEFAULT_SOURCE = 'antigravity';

const SHARED_LABEL_RE = /^[\p{L}\p{N}][\p{L}\p{M}\p{N} ._()+-]*$/u;
const VALID_STATUSES = new Set(['queued', 'in_progress', 'blocked', 'completed', 'failed', 'cancelled']);
const VALID_CHECK_STATUSES = new Set(['completed', 'failed']);
const VALID_TEXT_KINDS = new Set(['summary', 'verbatim']);

const COMMAND_TYPES = {
  assign: 'task_assigned',
  status: 'task_status_changed',
  message: 'agent_message',
  tool: 'tool_activity',
  check: 'check_result',
  'retire-check': 'check_retired',
  error: 'error',
};

export function slugifyAgent(name) {
  if (!name || typeof name !== 'string') return '';
  return name
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9._-]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 64);
}

export function sanitizeSummary(text, maxLen = 800) {
  if (typeof text !== 'string') return '';
  let clean = text
    .replace(/\r\n/g, '\n')
    .replace(/Bearer\s+[A-Za-z0-9._~+/-]{16,}/gi, 'Bearer [REDACTED]')
    .replace(/(DASHBOARD_(?:SYNC|LIVE)_TOKEN|API_KEY|SECRET|PASSWORD|TOKEN)\s*=\s*\S+/gi, '$1=[REDACTED]')
    .replace(/\bsk-[A-Za-z0-9_-]{16,}\b/g, '[REDACTED]')
    .trim();
  if (clean.length > maxLen) {
    clean = `${clean.slice(0, maxLen - 1)}…`;
  }
  return clean;
}

function validateSharedLabel(value, field) {
  if (typeof value !== 'string' || value.length === 0 || value.length > 96 || !SHARED_LABEL_RE.test(value)) {
    throw new Error(`Invalid ${field} "${value}": must be 1..96 chars matching letters/digits/space/._()+- and start with a letter or digit.`);
  }
  return value;
}

function readSessionContext(dir) {
  try {
    const raw = readFileSync(join(dir, '.antigravity-sessions.json'), 'utf8');
    return JSON.parse(raw);
  } catch {
    return null;
  }
}

function parseArgs(argv) {
  const cmd = argv[0];
  if (!cmd || cmd === '-h' || cmd === '--help') return { help: true };
  if (!Object.hasOwn(COMMAND_TYPES, cmd)) {
    throw new Error(`Unknown command "${cmd}". Expected one of: ${Object.keys(COMMAND_TYPES).join(', ')}`);
  }
  const opts = {};
  for (let i = 1; i < argv.length; i++) {
    const arg = argv[i];
    if (!arg.startsWith('--')) throw new Error(`Unexpected positional argument: ${arg}`);
    const key = arg.slice(2);
    const val = argv[i + 1];
    if (val === undefined || val.startsWith('--')) {
      throw new Error(`Missing value for --${key}`);
    }
    opts[key] = val;
    i++;
  }
  return { cmd, opts };
}

export function recordEvent(cmd, opts = {}) {
  const type = COMMAND_TYPES[cmd];
  if (!type) throw new Error(`Unknown event command: ${cmd}`);

  const dir = resolve(opts.dir || DEFAULT_DIR);
  const project = validateSharedLabel(opts.project || DEFAULT_PROJECT, 'project');
  const from = slugifyAgent(opts.from || 'coordinator');
  if (!from) throw new Error('A valid --from agent ID is required.');

  const to = opts.to ? slugifyAgent(opts.to) : null;
  const taskId = opts.task ? validateSharedLabel(opts.task, 'task_id') : null;
  const parentTaskId = opts['parent-task'] ? validateSharedLabel(opts['parent-task'], 'parent_task_id') : null;
  const checkId = opts.check ? validateSharedLabel(opts.check, 'check_id') : null;

  const text = sanitizeSummary(opts.text ?? '');
  if (!text) throw new Error('--text is required and must be a concise non-empty summary.');

  const textKind = opts['text-kind'] || 'summary';
  if (!VALID_TEXT_KINDS.has(textKind)) {
    throw new Error(`Invalid --text-kind "${textKind}": use "summary" or "verbatim".`);
  }

  let status = opts.status ?? null;
  if (cmd === 'assign') {
    if (!taskId) throw new Error('assign requires --task <task_id>.');
    if (!to) throw new Error('assign requires --to <agent_id>.');
    status = status || 'queued';
    if (!VALID_STATUSES.has(status)) throw new Error(`Invalid --status "${status}".`);
  } else if (cmd === 'status') {
    if (!taskId) throw new Error('status requires --task <task_id>.');
    if (!status || !VALID_STATUSES.has(status)) {
      throw new Error(`status requires --status (${[...VALID_STATUSES].join('|')}).`);
    }
  } else if (cmd === 'message') {
    if (!to) throw new Error('message requires --to <agent_id>.');
    status = null;
  } else if (cmd === 'check') {
    if (!checkId) throw new Error('check requires --check <check_id>.');
    if (!status || !VALID_CHECK_STATUSES.has(status)) {
      throw new Error('check requires --status completed|failed.');
    }
  } else if (cmd === 'retire-check') {
    if (!checkId) throw new Error('retire-check requires --check <check_id>.');
    status = null;
  } else if (status && !VALID_STATUSES.has(status)) {
    throw new Error(`Invalid --status "${status}".`);
  }

  const ctx = readSessionContext(dir);
  let sessionId = (opts['session-id'] || process.env.OMG_SESSION_ID || '').trim() || null;
  let parentSessionId = (opts['parent-session-id'] || process.env.OMG_PARENT_SESSION_ID || '').trim() || null;
  let model = (opts.model || process.env.OMG_AGENT_MODEL || '').trim() || null;
  const thinkingLevel = (opts['thinking-level'] || process.env.OMG_THINKING_LEVEL || '').trim() || null;

  if (!sessionId && ctx?.latestConversationId && from === 'coordinator') {
    sessionId = ctx.latestConversationId;
  }
  if (!model && sessionId && ctx?.sessions?.[sessionId]?.modelName) {
    model = ctx.sessions[sessionId].modelName;
  }

  const eventId = (opts['event-id'] || '').trim() || `${from}-${randomBytes(8).toString('hex')}`;
  const recordedAt = opts['recorded-at'] ? new Date(opts['recorded-at']).toISOString() : new Date().toISOString();

  const record = {
    event_id: eventId,
    recorded_at: recordedAt,
    project,
    source: opts.source || DEFAULT_SOURCE,
    type,
    task_id: taskId,
    from,
    to,
    text,
    text_kind: textKind,
  };

  if (parentTaskId) record.parent_task_id = parentTaskId;
  if (checkId) record.check_id = checkId;
  if (status) record.status = status;

  if (type === 'task_status_changed') {
    if (opts.blocker) record.blocker = sanitizeSummary(opts.blocker, 400);
    if (opts['next-action']) record.next_action = sanitizeSummary(opts['next-action'], 400);
    if (opts.verification) record.verification = sanitizeSummary(opts.verification, 600);
  }

  if (sessionId) {
    record.session_id = sessionId.slice(0, 256);
    if (parentSessionId && parentSessionId !== record.session_id) {
      record.parent_session_id = parentSessionId.slice(0, 256);
    }
  }
  if (model) record.model = model.slice(0, 160);
  if (thinkingLevel) record.thinking_level = thinkingLevel.slice(0, 64);

  mkdirSync(dir, { recursive: true });
  const filePath = join(dir, `${from}.jsonl`);
  appendFileSync(filePath, `${JSON.stringify(record)}\n`, 'utf8');
  return { filePath, record };
}

function usage() {
  console.log(`Usage: node scripts/activity-log.mjs <command> [options]

Commands:
  assign        --task ID --to AGENT --text SUMMARY [--from coordinator]
  status        --task ID --status STATE --from AGENT --text SUMMARY
                [--blocker TEXT] [--next-action TEXT] [--verification TEXT]
  message       --from AGENT --to AGENT --text SUMMARY [--task ID]
  check         --check ID --status completed|failed --from AGENT --text SUMMARY [--task ID]
  retire-check  --check ID --from AGENT --text REASON [--task ID]
  tool          --from AGENT --text SUMMARY [--task ID] [--to AGENT]
  error         --from AGENT --text SUMMARY [--task ID]

Common options:
  --dir PATH                 Override log directory (default: agent-activity/)
  --project NAME             Project name (default: omglang)
  --parent-task ID           Optional parent task ID
  --session-id ID            Real Antigravity conversation ID
  --parent-session-id ID     Parent conversation ID (for subagents)
  --model PROVIDER/MODEL     Reporting agent model
  --thinking-level LEVEL     Reporting agent thinking level (e.g. high)
  --event-id ID              Explicit unique event ID (auto-generated if omitted)
  --text-kind summary|verbatim`);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    const parsed = parseArgs(process.argv.slice(2));
    if (parsed.help) {
      usage();
      process.exit(0);
    }
    const { filePath, record } = recordEvent(parsed.cmd, parsed.opts);
    console.log(JSON.stringify({ ok: true, file: filePath, event_id: record.event_id, type: record.type }));
  } catch (err) {
    console.error(`activity-log error: ${err.message}`);
    process.exit(1);
  }
}
