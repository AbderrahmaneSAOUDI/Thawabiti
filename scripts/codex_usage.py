"""Report recent completed local turns for this checkout. Never print message data."""
import json
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def turns(stream):
    try:
        meta = json.loads(next(stream))
    except (StopIteration, json.JSONDecodeError):
        return
    if meta.get('type') != 'session_meta' or meta['payload'].get('cwd') != str(ROOT):
        return
    previous = None
    active = False
    for line in stream:
        try:
            item = json.loads(line)
        except json.JSONDecodeError:
            return  # A concurrent writer may still be appending this record.
        data = item.get('payload', {})
        kind = data.get('type')
        if item.get('type') == 'session_meta':
            if data.get('cwd') != str(ROOT):
                return
            active = False
        elif kind == 'task_started':
            active = True
            baseline = previous or (0, 0, 0)
            measured = False
            calls = chars = 0
        elif kind == 'token_count':
            usage = (data.get('info') or {}).get('total_token_usage')
            if usage:
                previous = tuple(usage.get(key, 0) for key in
                                 ('input_tokens', 'cached_input_tokens', 'output_tokens'))
                measured = True
        elif active and kind in ('function_call_output', 'custom_tool_call_output'):
            calls += 1
            result = data.get('output', '')
            if isinstance(result, list):
                chars += sum(len(x.get('text', '')) for x in result if isinstance(x, dict))
            elif isinstance(result, str):
                chars += len(result)
        elif active and kind == 'task_complete':
            active = False
            if measured:
                total, cached, output = (a - b for a, b in zip(previous, baseline))
                if total >= cached >= 0 and output >= 0:
                    yield (item.get('timestamp', '')[:19], data.get('duration_ms'),
                           data.get('time_to_first_token_ms'), total - cached,
                           cached, output, calls, chars)


def recent(folder):
    paths = sorted(folder.glob('*/*/*/rollout-*.jsonl'),
                   key=lambda path: path.stat().st_mtime, reverse=True)
    results = []
    for path in paths:
        if path.is_symlink():
            continue
        with path.open(encoding='utf-8') as stream:
            results.extend(turns(stream))
        if len(results) >= 5:
            break
    return sorted(results, key=lambda row: row[0], reverse=True)[:5]


if __name__ == '__main__':
    home = Path(os.environ.get('CODEX_HOME', Path.home() / '.codex'))
    print('Completed(UTC) ms first_ms uncached_in cached_in out tool_results text_chars')
    for row in recent(home / 'sessions'):
        print(*row)
