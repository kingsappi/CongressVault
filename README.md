# CongressVault

Federal election infrastructure with recursive proof validation and distributed tabulation for congressional voting.

## Description

CongressVault is a secure, blockchain-based voting system designed for congressional elections. It provides cryptographic proof validation, distributed vote counting, and tamper-resistant audit trails to ensure election integrity and transparency.

## Features

- **Secure Voting**: Cryptographic vote hashing with proof-chain validation
- **Distributed Tabulation**: Multiple independent nodes validate and count votes
- **Recursive Proof Validation**: Multi-level proof system for enhanced security
- **Tamper-Resistant Audit Trail**: Immutable blockchain-based vote recording
- **Candidate Management**: Registration and verification of congressional candidates
- **Election Lifecycle Management**: Complete control over election creation, execution, and closure
- **Access Control**: Role-based permissions for contract owner and authorized administrators
- **Voter Privacy**: Hash-based vote recording prevents vote disclosure while maintaining verifiability
- **Reputation-Based Tabulation**: Tabulation nodes maintain reputation scores based on performance

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest
- **Contract Version**: 1.0.0

### Data Structures

#### Elections
- District identification
- Block-height based voting windows
- Active status tracking
- Total vote counts
- Merkle root proof storage
- Tabulation completion status

#### Candidates
- Candidate identification and metadata
- Party affiliation
- Vote count tracking
- Verification status

#### Voter Records
- Vote casting status
- Cryptographic vote hash
- Proof chain (up to 10 levels)
- Timestamp recording

#### Tabulation Nodes
- Node operator identification
- Reputation scoring system
- Election processing history
- Active/inactive status

#### Proof Validations
- Hierarchical proof levels
- Parent-child proof relationships
- Validator tracking
- Block height recording

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js (for package management)
- A Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CongressVault
```

2. Navigate to the contract directory:
```bash
cd CongressVault_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating an Election

```clarity
;; Create a new election for a congressional district
;; Parameters: district name, start block, end block
(contract-call? .CongressVault create-election "CA-12" u1000 u2000)
```

### Registering a Candidate

```clarity
;; Register a candidate for an election
;; Parameters: election-id, candidate-id, name, party
(contract-call? .CongressVault register-candidate u0 u1 "Jane Smith" "Democratic")
```

### Casting a Vote

```clarity
;; Cast a vote with cryptographic proof
;; Parameters: election-id, candidate-id, vote-hash, proof-chain
(contract-call? .CongressVault cast-vote
    u0
    u1
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
    (list 0x0000000000000000000000000000000000000000000000000000000000000001))
```

### Registering a Tabulation Node

```clarity
;; Register as a distributed tabulation node
(contract-call? .CongressVault register-tabulation-node)
```

### Submitting Tabulation Results

```clarity
;; Submit vote counts from a tabulation node
;; Parameters: election-id, node-id, vote-counts, merkle-root
(contract-call? .CongressVault submit-tabulation
    u0
    u0
    (list u150 u125 u200)
    0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890)
```

### Closing an Election

```clarity
;; Close an active election
(contract-call? .CongressVault close-election u0)
```

### Finalizing Results

```clarity
;; Finalize tabulation with proof root
;; Parameters: election-id, final-proof-root
(contract-call? .CongressVault finalize-tabulation
    u0
    0xfinalproof1234567890abcdef1234567890abcdef1234567890abcdef12345678)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**create-election**
- **Description**: Initialize a new congressional election
- **Parameters**:
  - `district` (string-ascii 50): Congressional district identifier
  - `start-block` (uint): Block height when voting begins
  - `end-block` (uint): Block height when voting ends
- **Returns**: Election ID (uint)
- **Access**: Contract owner only
- **Errors**:
  - `err-owner-only` (u100): Caller is not the contract owner
  - `err-invalid-proof` (u105): End block must be after start block

**register-candidate**
- **Description**: Register a candidate for an election
- **Parameters**:
  - `election-id` (uint): Target election identifier
  - `candidate-id` (uint): Unique candidate identifier
  - `name` (string-ascii 100): Candidate full name
  - `party` (string-ascii 50): Political party affiliation
- **Returns**: Boolean success indicator
- **Access**: Contract owner only
- **Errors**:
  - `err-owner-only` (u100): Caller is not the contract owner
  - `err-election-not-found` (u102): Election does not exist
  - `err-election-closed` (u103): Election is not active

**close-election**
- **Description**: Close an active election
- **Parameters**:
  - `election-id` (uint): Election to close
- **Returns**: Boolean success indicator
- **Access**: Contract owner only
- **Errors**:
  - `err-owner-only` (u100): Caller is not the contract owner
  - `err-election-not-found` (u102): Election does not exist
  - `err-election-closed` (u103): Election is already closed

**add-admin**
- **Description**: Authorize an election administrator
- **Parameters**:
  - `admin` (principal): Address to authorize
- **Returns**: Boolean success indicator
- **Access**: Contract owner only

**remove-admin**
- **Description**: Revoke administrator authorization
- **Parameters**:
  - `admin` (principal): Address to revoke
- **Returns**: Boolean success indicator
- **Access**: Contract owner only

**finalize-tabulation**
- **Description**: Finalize election results with proof root
- **Parameters**:
  - `election-id` (uint): Election to finalize
  - `final-proof-root` (buff 32): Merkle root of final results
- **Returns**: Boolean success indicator
- **Access**: Contract owner only
- **Errors**:
  - `err-owner-only` (u100): Caller is not the contract owner
  - `err-election-not-found` (u102): Election does not exist
  - `err-invalid-tabulation` (u109): Tabulation already complete

#### Voting Functions

**cast-vote**
- **Description**: Cast a vote with cryptographic proof
- **Parameters**:
  - `election-id` (uint): Target election
  - `candidate-id` (uint): Selected candidate
  - `vote-hash` (buff 32): Cryptographic hash of vote
  - `proof-chain` (list 10 (buff 32)): Proof validation chain
- **Returns**: Boolean success indicator
- **Access**: Any principal (one vote per election)
- **Errors**:
  - `err-election-not-found` (u102): Election does not exist
  - `err-election-closed` (u103): Election is not active or outside voting window
  - `err-already-voted` (u104): Voter has already cast a vote
  - `err-invalid-candidate` (u106): Candidate does not exist or is not verified

#### Tabulation Functions

**register-tabulation-node**
- **Description**: Register as a distributed tabulation node
- **Parameters**: None
- **Returns**: Node ID (uint)
- **Access**: Any principal
- **Errors**:
  - `err-tabulation-node-exists` (u108): Node already registered

**submit-tabulation**
- **Description**: Submit vote count results from a tabulation node
- **Parameters**:
  - `election-id` (uint): Election being tabulated
  - `node-id` (uint): Tabulation node identifier
  - `vote-counts` (list 20 uint): Vote counts per candidate
  - `merkle-root` (buff 32): Merkle root of tabulation
- **Returns**: Boolean success indicator
- **Access**: Registered node operator only
- **Errors**:
  - `err-election-not-found` (u102): Election does not exist
  - `err-not-authorized` (u101): Caller is not the node operator or node is inactive
  - `err-election-active` (u107): Election must be closed before tabulation
  - `err-invalid-tabulation` (u109): Invalid tabulation data

**submit-proof-validation**
- **Description**: Submit recursive proof validation
- **Parameters**:
  - `election-id` (uint): Election identifier
  - `proof-level` (uint): Level in proof hierarchy
  - `proof-hash` (buff 32): Current proof hash
  - `parent-proof` (buff 32): Parent proof hash
- **Returns**: Boolean success indicator
- **Access**: Authorized administrators only
- **Errors**:
  - `err-election-not-found` (u102): Election does not exist
  - `err-not-authorized` (u101): Caller is not an authorized administrator

### Read-Only Functions

**get-election**
- **Description**: Retrieve election details
- **Parameters**: `election-id` (uint)
- **Returns**: Optional election data structure

**get-candidate**
- **Description**: Retrieve candidate information
- **Parameters**: `election-id` (uint), `candidate-id` (uint)
- **Returns**: Optional candidate data structure

**get-voter-record**
- **Description**: Retrieve voter record
- **Parameters**: `election-id` (uint), `voter` (principal)
- **Returns**: Optional voter record data structure

**has-voted**
- **Description**: Check if a voter has cast a vote
- **Parameters**: `election-id` (uint), `voter` (principal)
- **Returns**: Boolean

**get-tabulation-node**
- **Description**: Retrieve tabulation node information
- **Parameters**: `node-id` (uint)
- **Returns**: Optional node data structure

**get-node-tabulation**
- **Description**: Retrieve tabulation results from a specific node
- **Parameters**: `election-id` (uint), `node-id` (uint)
- **Returns**: Optional tabulation data structure

**get-proof-validation**
- **Description**: Retrieve proof validation record
- **Parameters**: `election-id` (uint), `proof-level` (uint)
- **Returns**: Optional proof validation data structure

**get-election-nonce**
- **Description**: Get the current election counter
- **Returns**: Uint representing next election ID

**get-tabulation-node-count**
- **Description**: Get the total number of tabulation nodes
- **Returns**: Uint count

**is-authorized-admin**
- **Description**: Check if a principal is an authorized administrator
- **Parameters**: `admin` (principal)
- **Returns**: Boolean

## Deployment Guide

### Testnet Deployment

1. Configure Testnet settings in `CongressVault_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Review and configure Mainnet settings in `CongressVault_contract/settings/Mainnet.toml`

2. Thoroughly test on Testnet before mainnet deployment

3. Deploy to Mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

4. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Steps

1. **Verify Contract**: Confirm contract is deployed and accessible
2. **Set Up Administrators**: Add authorized administrators using `add-admin`
3. **Configure Elections**: Create initial elections with appropriate parameters
4. **Register Candidates**: Add verified candidates for each election
5. **Establish Tabulation Network**: Recruit and register tabulation nodes
6. **Document Contract Address**: Record the deployed contract address for integration

## Security Notes

### Security Features

1. **Access Control**:
   - Contract owner has exclusive control over critical functions
   - Role-based authorization for administrators
   - Tabulation nodes must be registered operators

2. **Vote Integrity**:
   - One vote per principal per election enforced at contract level
   - Cryptographic vote hashing prevents tampering
   - Proof chains enable verification without compromising privacy

3. **Distributed Validation**:
   - Multiple tabulation nodes provide redundancy
   - Merkle root verification ensures result integrity
   - Recursive proof validation adds additional security layers

4. **Immutable Audit Trail**:
   - All votes recorded on blockchain
   - Timestamps prevent backdating
   - Block-height based voting windows prevent premature or delayed voting

### Security Considerations

1. **Owner Key Security**:
   - The contract owner key has significant privileges
   - Use hardware wallet or multi-signature wallet for owner account
   - Implement key rotation procedures

2. **Vote Privacy**:
   - Vote hashes should be generated with sufficient randomness
   - Off-chain systems must protect the hash-to-vote mapping
   - Consider zero-knowledge proof systems for enhanced privacy

3. **Proof Chain Validation**:
   - Current implementation uses simplified proof verification
   - Production deployment should implement full cryptographic verification
   - Consider integration with existing ZK-proof libraries

4. **Tabulation Node Trust**:
   - Initial reputation score is u100 for all nodes
   - Monitor node behavior and adjust reputation accordingly
   - Implement slashing mechanisms for malicious nodes

5. **Block-Height Timing**:
   - Carefully calculate start and end blocks
   - Account for Stacks block time variability
   - Consider time-lock mechanisms for critical operations

6. **Election Finality**:
   - Once tabulation is complete, results cannot be changed
   - Implement robust verification before calling `finalize-tabulation`
   - Consider multi-signature requirements for finalization

### Audit Recommendations

Before production use, conduct thorough security audits covering:
- Smart contract logic and access controls
- Cryptographic proof implementation
- Vote privacy mechanisms
- Distributed tabulation consensus
- Integration points with off-chain systems

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Only the contract owner can perform this action |
| u101 | err-not-authorized | Caller is not authorized for this operation |
| u102 | err-election-not-found | The specified election does not exist |
| u103 | err-election-closed | The election is closed or inactive |
| u104 | err-already-voted | The voter has already cast a vote in this election |
| u105 | err-invalid-proof | Invalid proof or proof verification failed |
| u106 | err-invalid-candidate | Candidate does not exist or is not verified |
| u107 | err-election-active | Operation requires election to be closed |
| u108 | err-tabulation-node-exists | Tabulation node already registered |
| u109 | err-invalid-tabulation | Invalid tabulation data or operation |

## License

This project is provided as-is for educational and developmental purposes. Ensure compliance with local election laws and regulations before any production deployment.

## Contributing

Contributions are welcome. Please ensure all changes maintain the security and integrity guarantees of the voting system.

## Disclaimer

This smart contract system is designed for congressional election infrastructure and involves critical democratic processes. Any deployment must undergo comprehensive security audits, legal review, and compliance verification. The authors assume no liability for misuse or deployment without proper security measures.
