import 'package:web3dart/web3dart.dart';
import 'package:http/http.dart' as http;
import '../core/constants/config.dart';

// ─── Exact ABI from Remix deployment ─────────────────────────────────────────
const String _contractAbi = r'''
[
  {
    "inputs": [],
    "stateMutability": "nonpayable",
    "type": "constructor"
  },
  {
    "anonymous": false,
    "inputs": [
      {"indexed": true,  "internalType": "string",  "name": "caseId",    "type": "string"},
      {"indexed": false, "internalType": "string",  "name": "cid",       "type": "string"},
      {"indexed": false, "internalType": "string",  "name": "hash",      "type": "string"},
      {"indexed": false, "internalType": "uint256", "name": "timestamp", "type": "uint256"},
      {"indexed": false, "internalType": "address", "name": "uploader",  "type": "address"}
    ],
    "name": "EvidenceStored",
    "type": "event"
  },
  {
    "inputs": [
      {"internalType": "string", "name": "_caseId",   "type": "string"},
      {"internalType": "string", "name": "_cid",      "type": "string"},
      {"internalType": "string", "name": "_hash",     "type": "string"},
      {"internalType": "bool",   "name": "_isPublic", "type": "bool"}
    ],
    "name": "storeEvidence",
    "outputs": [],
    "stateMutability": "nonpayable",
    "type": "function"
  },
  {
    "inputs": [
      {"internalType": "address", "name": "newOwner", "type": "address"}
    ],
    "name": "transferOwnership",
    "outputs": [],
    "stateMutability": "nonpayable",
    "type": "function"
  },
  {
    "inputs": [
      {"internalType": "string", "name": "_cid", "type": "string"}
    ],
    "name": "evidenceExists",
    "outputs": [
      {"internalType": "bool", "name": "exists", "type": "bool"}
    ],
    "stateMutability": "view",
    "type": "function"
  },
  {
    "inputs": [
      {"internalType": "string", "name": "_caseId", "type": "string"}
    ],
    "name": "getCidsByCase",
    "outputs": [
      {"internalType": "string[]", "name": "cids", "type": "string[]"}
    ],
    "stateMutability": "view",
    "type": "function"
  },
  {
    "inputs": [
      {"internalType": "string", "name": "_cid", "type": "string"}
    ],
    "name": "getEvidence",
    "outputs": [
      {"internalType": "string",  "name": "caseId",         "type": "string"},
      {"internalType": "string",  "name": "cid",            "type": "string"},
      {"internalType": "string",  "name": "hash",           "type": "string"},
      {"internalType": "uint256", "name": "timestamp",      "type": "uint256"},
      {"internalType": "address", "name": "uploaderWallet", "type": "address"},
      {"internalType": "bool",    "name": "isPublic",       "type": "bool"}
    ],
    "stateMutability": "view",
    "type": "function"
  },
  {
    "inputs": [
      {"internalType": "string", "name": "_cid", "type": "string"}
    ],
    "name": "getHash",
    "outputs": [
      {"internalType": "string", "name": "hash", "type": "string"}
    ],
    "stateMutability": "view",
    "type": "function"
  },
  {
    "inputs": [],
    "name": "owner",
    "outputs": [
      {"internalType": "address", "name": "", "type": "address"}
    ],
    "stateMutability": "view",
    "type": "function"
  },
  {
    "inputs": [],
    "name": "totalEvidence",
    "outputs": [
      {"internalType": "uint256", "name": "", "type": "uint256"}
    ],
    "stateMutability": "view",
    "type": "function"
  }
]
''';

class BlockchainService {
  BlockchainService._();
  static final BlockchainService instance = BlockchainService._();

  Web3Client? _client;
  DeployedContract? _contract;

  // ─── Init ─────────────────────────────────────────────────────────────────

  void _init() {
    if (_client != null) return;
    _client = Web3Client(AppConfig.rpcUrl, http.Client());
    _contract = DeployedContract(
      ContractAbi.fromJson(_contractAbi, 'EvidenceStore'),
      EthereumAddress.fromHex(AppConfig.contractAddress),
    );
  }

  // ─── Write: storeEvidence ─────────────────────────────────────────────────

  /// Store evidence record on Sepolia. Returns the transaction hash string.
  /// [privateKey] — hex string of the officer's Ethereum private key (no 0x prefix).
  Future<String> storeEvidence({
    required String privateKey,
    required String caseId,
    required String cid,
    required String hash,
    bool isPublic = false,
  }) async {
    _init();

    final credentials = EthPrivateKey.fromHex(privateKey);
    final fn = _contract!.function('storeEvidence');

    final txHash = await _client!.sendTransaction(
      credentials,
      Transaction.callContract(
        contract: _contract!,
        function: fn,
        parameters: [caseId, cid, hash, isPublic],
      ),
      chainId: 11155111, // Sepolia chain ID
    );

    return txHash;
  }

  // ─── Read: getEvidence ────────────────────────────────────────────────────

  /// Returns the full evidence record stored on-chain for a given CID.
  /// Returns null if the CID has not been recorded or call fails.
  Future<Map<String, dynamic>?> getEvidence(String cid) async {
    _init();
    try {
      final fn = _contract!.function('getEvidence');
      final result = await _client!.call(
        contract: _contract!,
        function: fn,
        params: [cid],
      );
      if (result.isEmpty) return null;
      return {
        'caseId':         result[0] as String,
        'cid':            result[1] as String,
        'hash':           result[2] as String,
        'timestamp':      (result[3] as BigInt).toString(),
        'uploaderWallet': (result[4] as EthereumAddress).hex,
        'isPublic':       result[5] as bool,
      };
    } catch (_) {
      return null;
    }
  }

  // ─── Read: getHash ────────────────────────────────────────────────────────

  /// Returns just the SHA-256 hash stored for a CID — cheapest verification call.
  Future<String?> getHashForCid(String cid) async {
    _init();
    try {
      final fn = _contract!.function('getHash');
      final result = await _client!.call(
        contract: _contract!,
        function: fn,
        params: [cid],
      );
      if (result.isEmpty) return null;
      return result[0] as String;
    } catch (_) {
      return null;
    }
  }

  // ─── Read: evidenceExists ─────────────────────────────────────────────────

  /// Returns true if a CID record has been stored on-chain.
  Future<bool> evidenceExists(String cid) async {
    _init();
    try {
      final fn = _contract!.function('evidenceExists');
      final result = await _client!.call(
        contract: _contract!,
        function: fn,
        params: [cid],
      );
      return result.isNotEmpty && (result[0] as bool);
    } catch (_) {
      return false;
    }
  }

  // ─── Read: getCidsByCase ──────────────────────────────────────────────────

  /// Returns all CIDs stored on-chain for a given caseId.
  Future<List<String>> getCidsByCase(String caseId) async {
    _init();
    try {
      final fn = _contract!.function('getCidsByCase');
      final result = await _client!.call(
        contract: _contract!,
        function: fn,
        params: [caseId],
      );
      if (result.isEmpty) return [];
      return List<String>.from(result[0] as List);
    } catch (_) {
      return [];
    }
  }

  // ─── Read: totalEvidence ──────────────────────────────────────────────────

  /// Returns total number of evidence records stored on-chain.
  Future<int> totalEvidence() async {
    _init();
    try {
      final fn = _contract!.function('totalEvidence');
      final result = await _client!.call(
        contract: _contract!,
        function: fn,
        params: [],
      );
      if (result.isEmpty) return 0;
      return (result[0] as BigInt).toInt();
    } catch (_) {
      return 0;
    }
  }

  // ─── Read: owner ──────────────────────────────────────────────────────────

  /// Returns the current owner address of the contract.
  Future<String?> getOwner() async {
    _init();
    try {
      final fn = _contract!.function('owner');
      final result = await _client!.call(
        contract: _contract!,
        function: fn,
        params: [],
      );
      if (result.isEmpty) return null;
      return (result[0] as EthereumAddress).hex;
    } catch (_) {
      return null;
    }
  }

  // ─── Dispose ──────────────────────────────────────────────────────────────

  void dispose() {
    _client?.dispose();
    _client = null;
    _contract = null;
  }
}