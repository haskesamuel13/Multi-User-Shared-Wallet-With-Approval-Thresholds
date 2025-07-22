# 🏦 Multi-User Shared Wallet With Approval Thresholds

A secure Clarity smart contract that enables multiple parties to manage shared funds with configurable approval thresholds. Perfect for families, DAOs, cooperatives, or any group that needs democratic financial management! 💰

## ✨ Features

- 👥 **Multi-user management**: Add/remove wallet members
- 🔒 **Approval thresholds**: Configurable minimum approvals required for withdrawals
- 💸 **Secure withdrawals**: Proposal-based spending with member voting
- ⏰ **Time-limited proposals**: Proposals expire after 144 blocks (~24 hours)
- 🎯 **Role-based access**: Only members can propose and approve transactions
- 💎 **STX deposits**: Easy fund deposits to the shared wallet

## 🚀 Quick Start

### Deploy the Contract

```bash
clarinet deploy
```

### Initialize the Wallet

```clarity
(contract-call? .Multi-User-Shared-Wallet initialize-wallet 
  (list 'SP1EXAMPLE1 'SP2EXAMPLE2 'SP3EXAMPLE3) u2)
```

### Deposit Funds 💰

```clarity
(contract-call? .Multi-User-Shared-Wallet deposit u1000000)
```

### Propose a Withdrawal 📝

```clarity
(contract-call? .Multi-User-Shared-Wallet propose-withdrawal 
  'SP1RECIPIENT 
  u500000 
  "Payment for services")
```

### Approve a Proposal ✅

```clarity
(contract-call? .Multi-User-Shared-Wallet approve-proposal u1)
```

### Execute the Proposal 🎯

```clarity
(contract-call? .Multi-User-Shared-Wallet execute-proposal u1)
```

## 📋 Contract Functions

### Public Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `initialize-wallet` | 🔧 Set up wallet with initial members and threshold | `initial-members`, `threshold` |
| `add-member` | ➕ Add a new wallet member | `new-member` |
| `remove-member` | ➖ Remove a wallet member | `member` |
| `deposit` | 💰 Deposit STX to the wallet | `amount` |
| `propose-withdrawal` | 📝 Create a withdrawal proposal | `recipient`, `amount`, `description` |
| `approve-proposal` | ✅ Approve a withdrawal proposal | `proposal-id` |
| `execute-proposal` | 🎯 Execute an approved proposal | `proposal-id` |

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-wallet-balance` | 💰 Get current wallet balance | `uint` |
| `get-proposal` | 📄 Get proposal details | `proposal-data` |
| `get-proposal-approvals` | 📊 Get approval count for proposal | `uint` |
| `get-threshold` | 🎚️ Get current approval threshold | `uint` |
| `check-member` | 👤 Check if user is a member | `bool` |
| `get-total-members` | 🔢 Get total member count | `uint` |

## 🔐 Security Features

- **Member-only access**: Only wallet members can propose and approve
- **Threshold validation**: Ensures democratic decision-making
- **Time expiration**: Proposals expire after 144 blocks
- **Balance checks**: Prevents overdrafts
- **Duplicate prevention**: No double-approvals allowed

## 🏗️ Project Structure

```
├── contracts/
│   └── Multi-User-Shared-Wallet.clar
├── tests/
├── Clarinet.toml
└── README.md
```

## 🧪 Testing

Run the test suite:

```bash
clarinet test
```

## 📊 Example Workflow

1. **Setup** 🔧: Deploy contract and initialize with 3 members, threshold of 2
2. **Fund** 💰: Members deposit STX into the shared wallet
3. **Propose** 📝: Member A proposes spending 100 STX on groceries
4. **Approve** ✅: Members B and C approve the proposal
5. **Execute** 🎯: Any member executes the approved proposal
6. **Complete** 🏁: Funds are transferred to the recipient

## ⚠️ Important Notes

- Proposals expire after 144 blocks (~24 hours)
- Only wallet members can interact with the contract
- Approval threshold must be ≥ 1 and ≤ total members
- Contract owner initializes the wallet once

## 🤝 Contributing

Feel free to open issues and pull requests to improve this shared wallet implementation!

## 📄 License

This project is open source and available under the MIT License.
