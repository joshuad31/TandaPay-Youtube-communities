import { spawnSync } from 'node:child_process';
import { mkdtempSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { createPublicClient, defineChain, encodeAbiParameters, getCreateAddress, http, keccak256, type Address } from 'viem';
import { generateCalendar } from './calendar';
import { communitySchema, validateSchema } from './schema';

const erc20Abi = [
  { type: 'function', name: 'decimals', stateMutability: 'view', inputs: [], outputs: [{ type: 'uint8' }] },
  { type: 'function', name: 'symbol', stateMutability: 'view', inputs: [], outputs: [{ type: 'string' }] },
] as const;
const tandaAbi = [
  { type: 'function', name: 'token', stateMutability: 'view', inputs: [], outputs: [{ type: 'address' }] },
  { type: 'function', name: 'communityId', stateMutability: 'view', inputs: [], outputs: [{ type: 'bytes32' }] },
  { type: 'function', name: 'charterHash', stateMutability: 'view', inputs: [], outputs: [{ type: 'bytes32' }] },
  { type: 'function', name: 'baseState', stateMutability: 'view', inputs: [], outputs: [{ type: 'uint8' }] },
  { type: 'function', name: 'monthCount', stateMutability: 'view', inputs: [], outputs: [{ type: 'uint256' }] },
  { type: 'function', name: 'calendarMonthsRemaining', stateMutability: 'view', inputs: [], outputs: [{ type: 'uint256' }] },
] as const;
const factoryAbi = [{ type: 'function', name: 'owner', stateMutability: 'view', inputs: [], outputs: [{ type: 'address' }] }] as const;
const PRESETS: Record<string, { chainId: number; name: string; explorerUrl: string }> = {
  local: { chainId: 31337, name: 'Anvil', explorerUrl: '' },
  testnet: { chainId: 84532, name: 'Base Sepolia', explorerUrl: 'https://sepolia.basescan.org' },
  base: { chainId: 8453, name: 'Base', explorerUrl: 'https://basescan.org' },
  polygon: { chainId: 137, name: 'Polygon', explorerUrl: 'https://polygonscan.com' },
};
const LIBRARIES = ['TandaPayLifecycleLib', 'TandaPayMemberLib', 'TandaPayClaimLib', 'TandaPaySettlementLib', 'TandaPayRoleLib', 'TandaPayViewLib'] as const;
const ANVIL_KEY = '0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80';

type Args = Record<string, string>;
function parseArgs(argv: string[]): Args {
  const args: Args = {};
  for (let i = 0; i < argv.length; i++) if (argv[i].startsWith('--')) {
    const key = argv[i].slice(2); const next = argv[i + 1];
    if (next && !next.startsWith('--')) { args[key] = next; i++; } else args[key] = 'true';
  }
  return args;
}
function run(command: string, args: string[], env: NodeJS.ProcessEnv = process.env) {
  const result = spawnSync(command, args, { cwd: process.cwd(), env, encoding: 'utf8' });
  if (result.status !== 0) throw new Error(`${command} failed (${result.status})\n${result.stdout}\n${result.stderr}`);
  return result.stdout;
}
function currentMonth(timeZone: string) {
  const parts = Object.fromEntries(new Intl.DateTimeFormat('en-US', { timeZone, year: 'numeric', month: 'numeric' }).formatToParts(new Date()).map(part => [part.type, part.value]));
  return { year: Number(parts.year), month: Number(parts.month) };
}
function sanitize(config: any) {
  const clone = JSON.parse(JSON.stringify(config));
  for (const key of Object.keys(clone)) if (/private|secret|api.?key|mnemonic|password/i.test(key)) delete clone[key];
  return clone;
}
function validateRoster(config: any) {
  const keys = new Set(config.initialMembers.map((member: any) => member.key.toLowerCase()));
  if (keys.size !== config.initialMembers.length) throw new Error('Founder keys must be unique');
  const counts = new Map<number, number>();
  config.initialMembers.forEach((member: any) => counts.set(member.subgroupId, (counts.get(member.subgroupId) || 0) + 1));
  for (const group of config.initialSubgroups) {
    const leader = config.initialMembers[group.leaderMemberId - 1];
    if (!leader) throw new Error(`Leader member ${group.leaderMemberId} does not exist`);
    const count = counts.get(leader.subgroupId) || 0;
    if (count < 4 || count > 7) throw new Error(`Leader ${group.leaderMemberId}'s subgroup must contain 4–7 founders`);
  }
  if (config.successorMemberIds.some((id: number) => id > config.initialMembers.length)) throw new Error('Successor member ID out of range');
}

async function deploy() {
  const args = parseArgs(process.argv.slice(2));
  if (!args.config) throw new Error('--config <community-config.json> is required');
  const config = JSON.parse(readFileSync(path.resolve(args.config), 'utf8'));
  validateSchema(config, communitySchema()); validateRoster(config);
  const preset = PRESETS[config.chain];
  if (!preset || preset.chainId !== config.chainId) throw new Error(`Chain-ID mismatch for ${config.chain}`);
  if (args.chain && args.chain !== config.chain) throw new Error(`--chain ${args.chain} does not match config chain ${config.chain}`);
  try { new Intl.DateTimeFormat('en-US', { timeZone: config.timeZone }); } catch { throw new Error('Invalid IANA timeZone'); }
  const chain = defineChain({ id: config.chainId, name: preset.name, nativeCurrency: { name: 'Ether', symbol: 'ETH', decimals: 18 }, rpcUrls: { default: { http: [config.rpcUrl] } } });
  const client = createPublicClient({ chain, transport: http(config.rpcUrl) });
  if (await client.getChainId() !== config.chainId) throw new Error('RPC eth_chainId differs from config chainId');
  const tokenCode = await client.getCode({ address: config.tokenAddress as Address });
  if (!tokenCode || tokenCode === '0x') throw new Error('Token address has no code');
  const [decimals, symbol] = await Promise.all([
    client.readContract({ address: config.tokenAddress as Address, abi: erc20Abi, functionName: 'decimals' }),
    client.readContract({ address: config.tokenAddress as Address, abi: erc20Abi, functionName: 'symbol' }),
  ]);
  if (Number(decimals) !== 6 || String(symbol) !== config.tokenSymbol) throw new Error(`Token identity mismatch: decimals=${decimals}, symbol=${symbol}`);
  const month = currentMonth(config.timeZone);
  const init = {
    initialCR: config.initialCR, secretary: config.secretary, advocate: config.advocate, successors: config.successorMemberIds,
    members: config.initialMembers, subgroups: config.initialSubgroups,
    calendar: generateCalendar(config.timeZone, month.year, month.month, 24),
  };
  const calendar = init.calendar;
  Object.assign(init, {
    memberKeys: config.initialMembers.map((member: any) => member.key),
    memberSubgroups: config.initialMembers.map((member: any) => member.subgroupId),
    memberPledges: config.initialMembers.map((member: any) => member.joiningPledgeHash),
    subgroupLeaders: config.initialSubgroups.map((group: any) => group.leaderMemberId),
    subgroupMetadata: config.initialSubgroups.map((group: any) => group.metadataHash),
    calendarYears: calendar.map((entry: any) => entry.year), calendarMonths: calendar.map((entry: any) => entry.month),
    calendarStage1Starts: calendar.map((entry: any) => entry.stage1Start), calendarStarts: calendar.map((entry: any) => entry.start),
    calendarEnds: calendar.map((entry: any) => entry.end), calendarStage3Ends: calendar.map((entry: any) => entry.stage3End),
  });
  const temp = mkdtempSync(path.join(tmpdir(), 'tandapay-deploy-'));
  const initFile = path.join(temp, 'initialize.json'); writeFileSync(initFile, JSON.stringify(init, null, 2));
  const signing: string[] = [];
  if (config.chainId === 31337) signing.push('--private-key', process.env.PRIVATE_KEY || ANVIL_KEY);
  else {
    if (process.env.PRIVATE_KEY) throw new Error('Raw PRIVATE_KEY is forbidden outside Anvil chain 31337');
    const modes = [args.account ? ['--account', args.account] : [], args.ledger ? ['--ledger'] : [], args.trezor ? ['--trezor'] : []].filter(items => items.length);
    if (modes.length !== 1) throw new Error('Use exactly one of --account, --ledger or --trezor outside Anvil');
    signing.push(...modes[0]);
  }
  run('forge', ['script', 'contracts/script/Deploy.s.sol:Deploy', '--broadcast', '--non-interactive', '--rpc-url', config.rpcUrl, '--chain-id', String(config.chainId), ...signing], {
    ...process.env, TOKEN_ADDRESS: config.tokenAddress, TIME_ZONE: config.timeZone, COMMUNITY_ID: config.communityId,
    CHARTER_HASH: config.charterHash, INITIALIZE: 'true', INIT_FILE: initFile,
  });
  await verifyAndRecord(config, client);
}

async function verifyAndRecord(config: any, client: ReturnType<typeof createPublicClient>) {
  const broadcastPath = path.resolve(`broadcast/Deploy.s.sol/${config.chainId}/run-latest.json`);
  const broadcast = JSON.parse(readFileSync(broadcastPath, 'utf8'));
  const factoryTx = broadcast.transactions?.find((tx: any) => tx.contractName === 'DeployerFactory' && tx.contractAddress);
  if (!factoryTx) throw new Error('Could not locate DeployerFactory in broadcast record');
  const factory = factoryTx.contractAddress as Address;
  const libraries = Object.fromEntries(LIBRARIES.map((name, index) => [name, getCreateAddress({ from: factory, nonce: BigInt(index + 1) })]));
  const communityAddress = getCreateAddress({ from: factory, nonce: 7n });
  const communityCode = await client.getCode({ address: communityAddress });
  const factoryOwner = await client.readContract({ address: factory, abi: factoryAbi, functionName: 'owner' });
  if (!communityCode || communityCode === '0x') throw new Error('Community contract code missing after deployment');
  for (const [name, address] of Object.entries(libraries)) {
    const code = await client.getCode({ address: address as Address });
    if (!code || code === '0x') throw new Error(`Linked library ${name} has no code at ${address}`);
  }
  const [token, communityId, charterHash, baseState, monthCount, monthsRemaining] = await Promise.all([
    client.readContract({ address: communityAddress, abi: tandaAbi, functionName: 'token' }),
    client.readContract({ address: communityAddress, abi: tandaAbi, functionName: 'communityId' }),
    client.readContract({ address: communityAddress, abi: tandaAbi, functionName: 'charterHash' }),
    client.readContract({ address: communityAddress, abi: tandaAbi, functionName: 'baseState' }),
    client.readContract({ address: communityAddress, abi: tandaAbi, functionName: 'monthCount' }),
    client.readContract({ address: communityAddress, abi: tandaAbi, functionName: 'calendarMonthsRemaining' }),
  ]);
  if (String(token).toLowerCase() !== config.tokenAddress.toLowerCase() || String(communityId).toLowerCase() !== config.communityId.toLowerCase() || String(charterHash).toLowerCase() !== config.charterHash.toLowerCase()) throw new Error('Deployed immutable identity mismatch');
  if (Number(baseState) === 0 || Number(monthCount) < 24 || Number(monthsRemaining) < 24) throw new Error('Initialization/calendar verification failed');
  const txs: Array<{ hash?: string; contractName: string | null; contractAddress: string | null; block: number | null }> = (broadcast.transactions || []).map((tx: any) => ({ hash: tx.hash, contractName: tx.contractName || null, contractAddress: tx.contractAddress || null, block: null }));
  for (const tx of txs) if (tx.hash) {
    try { tx.block = Number((await client.getTransactionReceipt({ hash: tx.hash as `0x${string}` })).blockNumber); } catch { /* retained as unverified */ }
  }
  const blocks = txs.map(tx => tx.block).filter((block: number | null) => block !== null) as number[];
  const deploymentBlock = blocks.length ? Math.min(...blocks) : 0;
  const constructorArgs = encodeAbiParameters([{ type: 'address' }, { type: 'address' }, { type: 'string' }, { type: 'bytes32' }, { type: 'bytes32' }], [config.tokenAddress, factoryOwner, config.timeZone, config.communityId, config.charterHash]);
  const linkArgs = LIBRARIES.flatMap(lib => ['--libraries', `contracts/TandaPay.sol:${lib}:${libraries[lib]}`]);
  let explorer = config.chainId === 31337 ? 'NOT_APPLICABLE' : 'STOP: ETHERSCAN_API_KEY missing';
  if (config.chainId !== 31337 && process.env.ETHERSCAN_API_KEY) {
    for (const [name, address] of Object.entries(libraries)) run('forge', ['verify-contract', address, `contracts/TandaPay.sol:${name}`, '--chain-id', String(config.chainId), '--etherscan-api-key', process.env.ETHERSCAN_API_KEY, ...linkArgs]);
    run('forge', ['verify-contract', communityAddress, 'contracts/TandaPay.sol:TandaPay', '--chain-id', String(config.chainId), '--etherscan-api-key', process.env.ETHERSCAN_API_KEY, '--constructor-args', constructorArgs, ...linkArgs]);
    explorer = 'PASS';
  }
  const status = config.chainId === 31337 || explorer === 'PASS' ? 'PASS' : 'STOP';
  const record = {
    status, chainId: config.chainId, communityName: config.communityName, communityAddress, factory, deployer: factoryOwner,
    tokenAddress: config.tokenAddress, libraries,
    bytecodeHashes: { community: keccak256(communityCode), ...Object.fromEntries(await Promise.all(Object.entries(libraries).map(async ([name, address]) => [name, keccak256((await client.getCode({ address: address as Address }))!)]))) },
    transactions: txs, deploymentBlock, explorer, calendarMonths: Number(monthCount), confirmations: config.confirmations,
    config: sanitize(config), calendarAuthorityRisk: 'D-8 unresolved: only the current deployer can append months; document accepted risk or obtain owner decision before changing authority.',
  };
  const dir = path.resolve(`deployments/${config.chainId}`); mkdirSync(dir, { recursive: true });
  writeFileSync(path.join(dir, `${config.communityName.replace(/[^a-z0-9_-]+/gi, '-')}.json`), JSON.stringify(record, null, 2));
  writeFileSync(path.resolve('web/public/runtime-config.json'), JSON.stringify({
    mode: 'viem', chainId: config.chainId, rpcUrl: config.rpcUrl, communityAddress, tokenAddress: config.tokenAddress,
    tokenSymbol: config.tokenSymbol, communityName: config.communityName, explorerUrl: config.explorerUrl,
    evidenceBaseUrl: config.evidenceUrl || '', corpusUrl: config.corpusUrl || '', deploymentBlock, logChunkSize: config.logChunkSize || 10_000, confirmations: config.confirmations,
  }, null, 2));
  console.log(JSON.stringify(record, null, 2));
  if (status !== 'PASS') process.exitCode = 2;
}

deploy().catch(error => { console.error(error instanceof Error ? error.message : error); process.exitCode = 1; });

