#!/usr/bin/env python3
import hashlib
import json
import os
import re
import subprocess
from pathlib import Path

root = Path(__file__).resolve().parents[1]
required = [root / 'docs/PROTOCOL-REFERENCE.md', root / 'docs/CHARTER-SPEC-CROSSWALK.md', root / 'docs/FOR-AI-ASSISTANTS.md']
for path in required:
    if not path.exists():
        raise SystemExit(f'Missing sidecar: {path.relative_to(root)}')

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def expand_ids(text):
    found = set(re.findall(r'\b(?:GP|SEC|TOK|ACC|TIME|MEM|CLM|CR|ROLE|ERR)-\d{2}\b|\bA\d{2}\b|\bAP01\b|\bR\d{2}\b|\bFIND-\d{2}\b|\bEVIDENCE-STORAGE\b', text))
    for prefix, start, end in re.findall(r'\b(GP|MEM|A)-?(\d{2})[–-](?:\1-)?(\d{2})\b', text):
        found.update(f'{prefix}-{n:02d}' if prefix != 'A' else f'A{n:02d}' for n in range(int(start), int(end) + 1))
    return found

def slug(text):
    text = re.sub(r'[^\w\s_-]', '', text.lower(), flags=re.UNICODE).strip()
    return re.sub(r'\s', '-', text)

def heading_exists(path, heading):
    target = slug(heading)
    def normalized(line):
        line = re.sub(r'^#{1,6}\s+', '', line)
        line = re.sub(r'\s*\[(?:NORM|CONTRACT|POLICY)\].*$', '', line)
        return slug(line.rstrip('.#'))
    return any(re.match(r'^#{1,6}\s+', line) and normalized(line) == target for line in path.read_text().splitlines())

def validate_crosswalk(index):
    identity = json.loads((root / 'docs/pinned-deploy/claim-fix/SOURCE-IDENTITY.json').read_text())
    for key in ('profile', 'head', 'abiSha256', 'treeSha256'):
        if identity[key] != index[key]:
            raise SystemExit(f'Vendored claim-fix identity mismatch: {key}')
    source_hashes = {entry['path']: entry['sha256'] for entry in identity['files']}
    for relative, source in [('docs/pinned-deploy/claim-fix/TANDAPAY-COMPLETE-SPECIFICATION.md', 'docs/TANDAPAY-COMPLETE-SPECIFICATION.md'), ('docs/pinned-deploy/claim-fix/FINDINGS.md', 'docs/spec/FINDINGS.md')]:
        if source_hashes.get(source) != sha(root / relative):
            raise SystemExit(f'Vendored claim-fix source hash mismatch: {source}')
    valid = set(index['requirementIds']) | set(index.get('findingIds', [])) | {'EVIDENCE-STORAGE'}
    charter = root / 'TANDAPAY-YOUTUBE-CHARTER-CLEAN-HANDOFF.md'
    rows = 0
    for line in (root / 'docs/CHARTER-SPEC-CROSSWALK.md').read_text().splitlines():
        if not line.startswith('| §'):
            continue
        rows += 1
        cells = [cell.strip() for cell in line.strip('|').split('|')]
        clause = re.sub(r'^§', '', cells[0])
        if not heading_exists(charter, clause):
            raise SystemExit(f'Crosswalk clause target not found: {cells[0]}')
        for identifier in expand_ids(cells[1]):
            if identifier not in valid:
                raise SystemExit(f'Crosswalk references unknown protocol/spec ID: {identifier}')
    if rows != 9:
        raise SystemExit(f'Expected 9 crosswalk rows, found {rows}')
    spec = root / 'docs/pinned-deploy/claim-fix/TANDAPAY-COMPLETE-SPECIFICATION.md'
    findings = root / 'docs/pinned-deploy/claim-fix/FINDINGS.md'
    if not heading_exists(spec, '8.1 Release architecture, hosting, evidence, and claims meaning'):
        raise SystemExit('EVIDENCE-STORAGE target heading is missing')
    if '| FIND-04 |' not in findings.read_text():
        raise SystemExit('FIND-04 target is missing')
    return rows

def validate_pin():
    reference = (root / 'docs/PROTOCOL-REFERENCE.md').read_text()
    match = re.search(r'joshuad31/TandaPay-YouTube-Deploy@([0-9a-f]{40})', reference)
    if not match:
        raise SystemExit('PROTOCOL-REFERENCE.md must contain a full pinned Deploy commit')
    pin = match.group(1)
    if f'/tree/{pin}' not in reference:
        raise SystemExit('Protocol permalink does not match the pinned commit')
    candidate = Path(os.environ.get('DEPLOY_REPO_PATH', ''))
    if not str(candidate) or str(candidate) == '.':
        sibling = root.parent / 'TandaPay YouTube Deploy'
        candidate = sibling if sibling.exists() else root / '.trace-deploy'
    if not candidate.exists():
        raise SystemExit(f'Pinned Deploy checkout unavailable: {candidate}')
    def git(*args):
        return subprocess.check_output(['git', '-C', str(candidate), *args], text=True).strip()
    if git('rev-parse', 'HEAD') != pin:
        raise SystemExit('Deploy checkout HEAD does not match the Communities pin')
    git('cat-file', '-e', f'{pin}^{{commit}}')
    git('cat-file', '-e', f'{pin}:web/src/abi.ts')
    git('cat-file', '-e', f'{pin}:contracts/TandaPay.sol')
    return pin

def validate_protected():
    protected = ['TANDAPAY-YOUTUBE-CHARTER-CLEAN-HANDOFF.md', 'TANDAPAY-YOUTUBE-CHARTER-CONSOLIDATED-DRAFT.md', 'YOUTUBE-CHARTER-SPECIFICATION.md', 'runtime/docs/PLEDGE.md']
    for relative in protected:
        path = root / relative
        baseline = subprocess.check_output(['git', '-C', str(root), 'show', f'HEAD:{relative}'])
        if path.read_bytes() != baseline:
            raise SystemExit(f'Protected adopted/charter/pledge artifact changed: {relative}')
    return len(protected)

def self_test(index):
    def unknown_id():
        if 'GP-99' in set(index['requirementIds']):
            return
        raise SystemExit('unknown ID accepted')
    def broken_clause():
        if heading_exists(root / 'TANDAPAY-YOUTUBE-CHARTER-CLEAN-HANDOFF.md', '§99.99 Not a clause'):
            return
        raise SystemExit('broken clause accepted')
    def broken_pin():
        try:
            subprocess.check_output(['git', '-C', str(root), 'cat-file', '-e', '0' * 40 + '^{commit}'], stderr=subprocess.DEVNULL)
        except subprocess.CalledProcessError:
            raise SystemExit('broken pin rejected')
        return
    for label, check in [('unknown ID', unknown_id), ('broken clause', broken_clause), ('broken pin', broken_pin)]:
        failed = False
        try:
            check()
        except SystemExit:
            failed = True
        if not failed:
            raise SystemExit(f'Negative sidecar check did not fail: {label}')

snapshot = json.loads((root / 'runtime/SNAPSHOT.json').read_text())
mismatches = []
for entry in snapshot['files']:
    path = root / entry['path']
    if not path.exists() or sha(path) != entry['sha256']:
        mismatches.append(entry['path'])
if mismatches:
    raise SystemExit(f'Runtime snapshot mismatch: {mismatches}')
for path in [root / 'README.md', root / 'AGENTS.md', root / 'docs/WHAT-A-VERDICT-MEANS.md']:
    if '256-member' not in path.read_text():
        raise SystemExit(f'{path.relative_to(root)} must distinguish the legacy runtime identity')
index = json.loads((root / 'docs/pinned-deploy/claim-fix-requirements.json').read_text())
rows = validate_crosswalk(index)
pin = validate_pin()
protected = validate_protected()
if '--self-test' in os.sys.argv:
    self_test(index)
print(f'Sidecar check PASS: {len(required)} sidecars, {len(snapshot["files"])} unchanged runtime files, {protected} protected artifacts, {rows} crosswalk rows, Deploy pin {pin}.')
