# EvidenceSecure

**Digital Case Evidence Management for Police & Court**

A production-quality Flutter application for managing digital case evidence with blockchain integrity verification.

---

## Tech Stack

| Layer | Technology |
|---|---|
| Frontend | Flutter 3.x, Material 3 |
| Backend | Supabase (PostgreSQL) |
| File Storage | IPFS via Pinata |
| Blockchain | Ethereum Sepolia (web3dart) |
| State Management | Provider |
| Architecture | Clean Architecture (Repository + Service) |

---

## Project Structure

```
lib/
├── main.dart
├── core/
│   ├── constants/config.dart       # All API keys & constants
│   ├── theme/theme.dart            # Material 3 theme (light + dark)
│   └── utils/utils.dart            # DateFormatter, RoleHelper, Validators
├── models/
│   ├── case_model.dart
│   ├── evidence_model.dart
│   └── user_model.dart
├── services/
│   ├── supabase_service.dart       # Supabase auth + DB
│   ├── ipfs_service.dart           # Pinata upload / IPFS download
│   ├── blockchain_service.dart     # web3dart Sepolia calls
│   ├── hash_service.dart           # SHA-256 hashing
│   └── location_service.dart       # GPS coordinates
├── repositories/
│   ├── case_repository.dart
│   └── evidence_repository.dart    # Upload & verify orchestration
├── providers/
│   ├── auth_provider.dart
│   ├── case_provider.dart
│   └── evidence_provider.dart
├── screens/
│   ├── auth/login_screen.dart
│   ├── home/
│   │   ├── dashboard_screen.dart   # Bottom nav shell
│   │   ├── home_screen.dart        # Latest evidence (grouped by case)
│   │   └── case_details_screen.dart
│   ├── upload/upload_evidence_screen.dart
│   ├── verify/verify_screen.dart
│   └── profile/profile_screen.dart
└── widgets/
    ├── case_card.dart
    ├── evidence_card.dart
    ├── file_preview.dart
    ├── loading_widget.dart
    └── app_error_widget.dart

contracts/
└── EvidenceStore.sol               # Solidity smart contract (Sepolia)
```

---

## Supabase Setup

### 1. Create Tables

```sql
-- cases
CREATE TABLE cases (
  case_id      TEXT PRIMARY KEY,
  title        TEXT NOT NULL,
  crime_type   TEXT,
  station      TEXT,
  lead_officer TEXT,
  court_ref    TEXT,
  status       TEXT DEFAULT 'open',
  created_at   TIMESTAMPTZ DEFAULT NOW(),
  updated_at   TIMESTAMPTZ DEFAULT NOW()
);

-- evidence
CREATE TABLE evidence (
  evidence_id      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  case_id          TEXT REFERENCES cases(case_id),
  file_type        TEXT,
  description      TEXT,
  officer_uploader TEXT,
  timestamp        TIMESTAMPTZ,
  gps_location     TEXT,
  device_id        TEXT,
  hash             TEXT,
  cid              TEXT,
  tx_hash          TEXT,
  is_public        BOOLEAN DEFAULT FALSE,
  created_at       TIMESTAMPTZ DEFAULT NOW()
);

-- audit_logs
CREATE TABLE audit_logs (
  log_id    UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id   UUID,
  action    TEXT,
  case_id   TEXT,
  timestamp TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for performance
CREATE INDEX idx_evidence_case_id    ON evidence(case_id);
CREATE INDEX idx_evidence_created_at ON evidence(created_at DESC);
CREATE INDEX idx_evidence_is_public  ON evidence(is_public);
CREATE INDEX idx_cases_created_at    ON cases(created_at DESC);
```

### 2. Row Level Security (RLS)

```sql
-- Enable RLS
ALTER TABLE evidence ENABLE ROW LEVEL SECURITY;
ALTER TABLE cases    ENABLE ROW LEVEL SECURITY;

-- Police/admin can insert
CREATE POLICY "police_insert_evidence" ON evidence
  FOR INSERT TO authenticated
  USING (auth.jwt()->>'role' IN ('police','admin'));

-- All authenticated users can read public evidence
CREATE POLICY "view_public_evidence" ON evidence
  FOR SELECT TO authenticated
  USING (is_public = TRUE);

-- Evidence owner can read all their uploads
CREATE POLICY "view_own_evidence" ON evidence
  FOR SELECT TO authenticated
  USING (officer_uploader = auth.jwt()->>'email');
```

### 3. Set User Roles in Supabase

In Supabase Dashboard → Authentication → Users → Edit user → User Metadata:

```json
{
  "role": "police",
  "name": "John Doe",
  "station": "Central Station",
  "badge_id": "PD-12345",
  "wallet_address": "0xYOUR_WALLET"
}
```

Roles: `police` | `court` | `admin`

---

## Smart Contract Deployment

### 1. Deploy EvidenceStore.sol

Using Remix IDE or Hardhat:

```bash
# Install hardhat
npm install -g hardhat

# Compile
npx hardhat compile

# Deploy to Sepolia
npx hardhat run scripts/deploy.js --network sepolia
```

### 2. Update Config

After deployment, paste the contract address into `lib/core/constants/config.dart`:

```dart
static const String contractAddress = '0xYOUR_CONTRACT_ADDRESS';
```

---

## Pinata Setup

1. Sign up at https://pinata.cloud
2. Create an API Key with `pinFileToIPFS` permission
3. Copy the JWT and paste into `config.dart`:

```dart
static const String pinataJwt = 'YOUR_PINATA_JWT';
```

---

## Running the App

```bash
# Get dependencies
flutter pub get

# Run on device
flutter run

# Build Android APK
flutter build apk --release

# Build iOS
flutter build ios --release
```

---

## Upload Flow

```
1. Officer selects file
2. SHA-256 hash computed locally
3. File uploaded to Pinata → receive CID
4. CID + hash stored on Ethereum Sepolia (tx_hash recorded)
5. Metadata saved to Supabase evidence table
6. Audit log entry created
```

## Verify Flow

```
1. User enters Case ID
2. Evidence list fetched from Supabase
3. User clicks Verify on specific evidence
4. File downloaded from IPFS via CID
5. SHA-256 recomputed from downloaded bytes
6. Compared against:
   - Supabase stored hash   → DB match
   - Blockchain stored hash → On-chain match
7. Result: SAFE (green) or TAMPERED (red)
```

---

## Role Permissions

| Action | Police | Court | Admin |
|--------|--------|-------|-------|
| Login | ✓ | ✓ | ✓ |
| View Evidence | ✓ | ✓ | ✓ |
| Upload Evidence | ✓ | ✗ | ✓ |
| Verify Evidence | ✓ | ✓ | ✓ |
| Manage Visibility | DB only | DB only | DB only |

> Evidence `is_public` flag is controlled **only from the Supabase database**, never from the app UI.

---

## Security Notes

- Never commit real API keys to version control
- Use `flutter_secure_storage` for sensitive values in production
- Private key for blockchain transactions should use hardware wallet or MPC in production
- Enable Supabase RLS on all tables before going to production
