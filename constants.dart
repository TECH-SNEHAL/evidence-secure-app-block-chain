// lib/utils/constants.dart
class Constants {
  static const String supabaseUrl = 'https://mdsthzwouvudelfmmfzl.supabase.co';
  static const String supabaseAnonKey = 'PUT_YOUR_JWT_OR_API_KEY_HERE';
  static const String rpcUrl = 'https://sepolia.infura.io/v3/PUT_YOUR_RPC_PROJECT_KEY_HERE';
  static const String contractAddress = '0x4A75634d2a91A216965A4E36C345336E0393307c';
  static const List<dynamic> contractAbi = [
    {
      "inputs": [
        {"internalType": "string", "name": "caseId", "type": "string"},
        {"internalType": "string", "name": "cid", "type": "string"},
        {"internalType": "string", "name": "hash", "type": "string"},
        {"internalType": "string", "name": "fileType", "type": "string"},
        {"internalType": "bool", "name": "isPublic", "type": "bool"},
        {"internalType": "uint256", "name": "timestamp", "type": "uint256"},
        {"internalType": "address", "name": "uploader", "type": "address"}
      ],
      "name": "addEvidence",
      "outputs": [],
      "stateMutability": "nonpayable",
      "type": "function"
    },
    {
      "anonymous": false,
      "inputs": [
        {"indexed": false, "internalType": "string", "name": "caseId", "type": "string"},
        {"indexed": false, "internalType": "string", "name": "cid", "type": "string"},
        {"indexed": false, "internalType": "address", "name": "uploader", "type": "address"}
      ],
      "name": "EvidenceAdded",
      "type": "event"
    },
    {
      "inputs": [
        {"internalType": "string", "name": "", "type": "string"},
        {"internalType": "uint256", "name": "", "type": "uint256"}
      ],
      "name": "caseEvidences",
      "outputs": [
        {"internalType": "string", "name": "cid", "type": "string"},
        {"internalType": "string", "name": "hash", "type": "string"},
        {"internalType": "string", "name": "fileType", "type": "string"},
        {"internalType": "bool", "name": "isPublic", "type": "bool"},
        {"internalType": "uint256", "name": "timestamp", "type": "uint256"},
        {"internalType": "address", "name": "uploader", "type": "address"}
      ],
      "stateMutability": "view",
      "type": "function"
    },
    {
      "inputs": [
        {"internalType": "string", "name": "caseId", "type": "string"},
        {"internalType": "uint256", "name": "index", "type": "uint256"}
      ],
      "name": "getEvidence",
      "outputs": [
        {"internalType": "string", "name": "cid", "type": "string"},
        {"internalType": "string", "name": "hash", "type": "string"},
        {"internalType": "string", "name": "fileType", "type": "string"},
        {"internalType": "bool", "name": "isPublic", "type": "bool"},
        {"internalType": "uint256", "name": "timestamp", "type": "uint256"},
        {"internalType": "address", "name": "uploader", "type": "address"}
      ],
      "stateMutability": "view",
      "type": "function"
    },
    {
      "inputs": [
        {"internalType": "string", "name": "caseId", "type": "string"}
      ],
      "name": "getEvidenceCount",
      "outputs": [
        {"internalType": "uint256", "name": "", "type": "uint256"}
      ],
      "stateMutability": "view",
      "type": "function"
    }
  ];
  static const String pinataUrl = 'https://api.pinata.cloud/pinning/pinFileToIPFS';
  static const String pinataJwt = 'PUT_YOUR_JWT_OR_API_KEY_HERE';
  static const String ipfsGateway = 'https://beige-giant-albatross-573.mypinata.cloud/ipfs';
}

//key: 'private_key',
    // value: 'PUT_YOUR_WALLET_PRIVATE_KEY_HERE'