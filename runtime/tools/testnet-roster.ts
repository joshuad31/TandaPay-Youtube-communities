import { spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { generatePrivateKey, privateKeyToAccount } from 'viem/accounts';

function arg(name: string) { const index = process.argv.indexOf(`--${name}`); return index >= 0 ? process.argv[index + 1] : undefined; }
function run(args: string[]) {
  const result = spawnSync('cast', args, { encoding: 'utf8' });
  if (result.status !== 0) throw new Error(`cast ${args[0]} failed\n${result.stdout}\n${result.stderr}`);
  return result.stdout.trim();
}
const rpc = arg('rpc-url'); const token = arg('token'); const deployer = arg('account');
if (!rpc || !token || !deployer) throw new Error('--rpc-url, --token and --account are required');
const chainId = Number(BigInt(run(['chain-id', '--rpc-url', rpc])));
if (chainId === 8453 || chainId === 137) throw new Error('Refusing mainnet roster generation; use a public testnet');
const dir = path.resolve(arg('keystore-dir') || 'testnet-rosters'); mkdirSync(dir, { recursive: true });
const password = process.env.ROSTER_PASSWORD || `tandapay-test-${Date.now()}`;
const roster: any[] = [];
for (let i = 0; i < 12; i++) {
  const privateKey = generatePrivateKey(); const account = privateKeyToAccount(privateKey);
  const name = `tandapay-founder-${i + 1}`;
  run(['wallet', 'import', name, '--private-key', privateKey, '--keystore-dir', dir, '--unsafe-password', password]);
  run(['send', account.address, '--value', '0.01ether', '--account', deployer, '--rpc-url', rpc]);
  run(['send', token, 'transfer(address,uint256)', account.address, '1000000000', '--account', deployer, '--rpc-url', rpc]);
  roster.push({ memberId: i + 1, name, address: account.address, subgroupId: Math.floor(i / 4) + 1, keystore: path.join(dir, `${name}.json`), password, testOnly: true });
}
writeFileSync(path.join(dir, 'roster.json'), JSON.stringify({ chainId, testOnly: true, password, founders: roster }, null, 2));
console.log('TEST-ONLY roster generated. Never reuse these keys or fund them on mainnet.');
console.log('Import each encrypted keystore into Rabby or MetaMask using the password below, or use the printed test-only account names with Foundry.');
console.log(JSON.stringify({ chainId, password, founders: roster }, null, 2));
