class AppConfig {
  AppConfig._();

  // ─── Supabase ───────────────────────────────────────────────────────────────
  // Found in: Supabase Dashboard → Settings → API → Project URL & anon public key
  static const String supabaseUrl =
      'https://mdsthzwouvudelfmmfzl.supabase.co';
  static const String supabaseAnonKey =
      'PUT_YOUR_JWT_OR_API_KEY_HERE';
  //  ↑ Go to Supabase → Settings → API → copy the "anon public" key

  // ─── Blockchain / Sepolia ───────────────────────────────────────────────────
  // Infura RPC endpoint for Ethereum Sepolia testnet
  static const String rpcUrl =
      'https://sepolia.infura.io/v3/PUT_YOUR_RPC_PROJECT_KEY_HERE';

  // Your deployed EvidenceStore contract address on Sepolia
  static const String contractAddress =
      '0x0dFAC554063bae27E900af9E8dd9992BF41D61c0';

  // ─── Deployer Private Key ───────────────────────────────────────────────────
  // The private key of the MetaMask wallet that deployed the contract.
  // Used automatically in background for every blockchain transaction.
  // Officers NEVER see or touch this key.
  // Paste WITHOUT the 0x prefix (64 hex characters only).
  static const String deployerPrivateKey =
      'PUT_YOUR_WALLET_PRIVATE_KEY_HERE';
  //  ↑ MetaMask → Account (⋮) → Account Details → Export Private Key

  // ─── Pinata / IPFS ─────────────────────────────────────────────────────────
  // Pinata upload endpoint (do not change this URL)
  static const String pinataUrl =
      'https://api.pinata.cloud/pinning/pinFileToIPFS';

  // Your Pinata API JWT (Admin key recommended)
  // Found in: Pinata Dashboard → API Keys → Create Key → Admin ON → Copy JWT
  static const String pinataJwt =
      'PUT_YOUR_JWT_OR_API_KEY_HERE';

  // Your Pinata dedicated gateway (no trailing slash)
  // Found in: Pinata Dashboard → Gateways → copy your gateway domain
  static const String ipfsGateway =
      'https://beige-giant-albatross-573.mypinata.cloud/ipfs';
  //  ↑ No slash at end — the code adds /CID automatically

  // ─── App Settings ───────────────────────────────────────────────────────────
  static const String appName             = 'EvidenceSecure';
  static const int    latestEvidenceLimit = 10;  // Home screen evidence count
  static const int    paginationPageSize  = 20;  // Cases pagination

  // ─── User Roles ─────────────────────────────────────────────────────────────
  // These must match the "role" value in Supabase user metadata exactly
  static const String rolePolice = 'police';  // 4 tabs + upload
  static const String roleCourt  = 'court';   // 3 tabs, no upload
  static const String roleAdmin  = 'admin';   // 4 tabs + upload + manage

  // ─── Supabase Table Names ────────────────────────────────────────────────────
  static const String casesTable     = 'cases';
  static const String evidenceTable  = 'evidence';
  static const String auditLogsTable = 'audit_logs';
}