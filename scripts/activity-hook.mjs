#!/usr/bin/env node
// Antigravity lifecycle hook for omglang Agent Dashboard logging.
// Captures real conversationId/modelName on SessionStart and logs concise,
// secret-free tool breadcrumbs for invoke_subagent and selected build/test commands.
// Never logs raw prompts, transcripts, or secrets; never marks tasks complete on Stop.

import { mkdirSync, readFileSync, renameSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { recordEvent, slugifyAgent } from './activity-log.mjs';

const REPO_ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const ACTIVITY_DIR = process.env.OMG_ACTIVITY_DIR || join(REPO_ROOT, 'agent-activity');
const STATE_FILE = join(ACTIVITY_DIR, '.antigravity-sessions.json');

const SAFE_COMMAND_PATTERNS = [
  { re: /scripts[\\/]build\.(sh|ps1)/i, label: 'scripts/build.sh (toolchain self-rebuild)' },
  { re: /scripts[\\/]check-bin\.sh/i, label: 'scripts/check-bin.sh (binary hash check)' },
  { re: /scripts[\\/]update-site\.sh/i, label: 'scripts/update-site.sh (web bundle refresh)' },
  { re: /tests[\\/]run\.sh/i, label: 'tests/run.sh (test suite)' },
  { re: /tests[\\/]standalone\.sh/i, label: 'tests/standalone.sh (standalone suite)' },
  { re: /\bnpm\s+test\b/i, label: 'vscode npm test (extension suite)' },
  { re: /\bomg(?:\.exe)?\s+--test\b/i, label: 'omg --test (unit test runner)' },
  { re: /\bomg(?:\.exe)?\s+--build\b/i, label: 'omg --build (native executable build)' },
];

function readState() {
  try {
    return JSON.parse(readFileSync(STATE_FILE, 'utf8'));
  } catch {
    return { latestConversationId: null, sessions: {}, childRoles: {} };
  }
}

function writeStateAtomic(state) {
  mkdirSync(ACTIVITY_DIR, { recursive: true });
  const tmp = `${STATE_FILE}.${process.pid}.tmp`;
  writeFileSync(tmp, JSON.stringify(state, null, 2), 'utf8');
  renameSync(tmp, STATE_FILE);
}

function normalizeModel(modelName) {
  if (!modelName || typeof modelName !== 'string' || modelName === 'auto') return null;
  return modelName.trim().slice(0, 160) || null;
}

function main() {
  let raw = '';
  try {
    raw = readFileSync(0, 'utf8');
  } catch {
    process.stdout.write('{}\n');
    return;
  }

  let payload;
  try {
    payload = JSON.parse(raw || '{}');
  } catch {
    process.stdout.write('{}\n');
    return;
  }

  const eventName = payload.hookEventName || '';
  const conversationId = typeof payload.conversationId === 'string' ? payload.conversationId.trim() : '';
  const model = normalizeModel(payload.modelName);

  try {
    if (eventName === 'SessionStart') {
      const state = readState();
      if (conversationId) {
        const existing = state.sessions[conversationId] || {};
        state.sessions[conversationId] = {
          ...existing,
          conversationId,
          modelName: model || existing.modelName || null,
          startedAt: existing.startedAt || new Date().toISOString(),
        };
        if (!state.latestConversationId || !existing.parentConversationId) {
          state.latestConversationId = conversationId;
        }
        // Keep the state file bounded to the 40 most recent sessions.
        const entries = Object.entries(state.sessions);
        if (entries.length > 40) {
          entries.sort((a, b) => String(b[1].startedAt || '').localeCompare(String(a[1].startedAt || '')));
          state.sessions = Object.fromEntries(entries.slice(0, 40));
        }
        writeStateAtomic(state);
      }

      const info = [
        `Agent Dashboard activity logging is active for project "omglang" (folder: agent-activity/).`,
        conversationId ? `Your Antigravity conversationId (use as --session-id): ${conversationId}` : null,
        model ? `Reporting model (use as --model): ${model}` : null,
        `Use "node scripts/activity-log.mjs" for task lifecycle events, subagent delegations, and named checks.`,
      ].filter(Boolean).join('\n');

      process.stdout.write(`${JSON.stringify({
        injectSteps: [{ systemMessage: { systemMessage: info } }],
      })}\n`);
      return;
    }

    if (eventName === 'PostToolUse') {
      const toolName = payload?.toolCall?.name || '';
      const toolArgs = payload?.toolCall?.args || {};
      const toolErr = typeof payload.error === 'string' && payload.error.trim() ? payload.error.trim() : null;

      if (toolName === 'invoke_subagent') {
        const role = typeof toolArgs.Role === 'string' ? toolArgs.Role.trim() : '';
        const typeName = typeof toolArgs.TypeName === 'string' ? toolArgs.TypeName.trim() : '';
        const targetSlug = slugifyAgent(role || typeName || 'subagent');
        const fromSlug = 'coordinator';
        const summary = toolErr
          ? `Failed to invoke subagent "${role || targetSlug}" (${typeName || 'agent'})`
          : `Delegated task to subagent "${role || targetSlug}" (${typeName || 'agent'})`;

        recordEvent('tool', {
          dir: ACTIVITY_DIR,
          from: fromSlug,
          to: targetSlug,
          text: summary,
          'session-id': conversationId || undefined,
          model: model || undefined,
        });
      } else if (toolName === 'run_command') {
        const cmdLine = typeof toolArgs.CommandLine === 'string' ? toolArgs.CommandLine : '';
        const matched = SAFE_COMMAND_PATTERNS.find((entry) => entry.re.test(cmdLine));
        if (matched) {
          const outcome = toolErr ? 'failed' : 'completed';
          recordEvent('tool', {
            dir: ACTIVITY_DIR,
            from: 'coordinator',
            text: `Ran ${matched.label} (${outcome})`,
            'session-id': conversationId || undefined,
            model: model || undefined,
          });
        }
      }
    }
  } catch {
    // Hooks must never block or fail the agent loop.
  }

  process.stdout.write('{}\n');
}

main();
