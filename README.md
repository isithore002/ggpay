# GiggyPay 💰⚡

**The fastest, cheapest way to pay freelancers — across any blockchain — with milestone-based escrow and instant releases.**

![GiggyPay Banner](https://via.placeholder.com/1200x400/0a0a0f/22c55e?text=GiggyPay)

## 🎯 Problem

The freelance economy is worth **$1.5 trillion** — and the payment layer is completely broken.

- Freelancers wait **5-7 business days** for payments
- Platforms take **20%+ fees**
- Cross-chain payments are a nightmare
- No escrow protection = trust issues

## 💡 Solution

GiggyPay is a **payment rail** for freelancers. Not a marketplace — a specialized payment infrastructure that enables:

- **Milestone-based escrow** — Funds locked until work is approved
- **Instant off-chain payments** — Via Yellow Network state channels
- **Cross-chain deposits & withdrawals** — Pay from any chain, cash out to any chain
- **ENS identity** — No more 42-character addresses

## ⚡ Key Features

| Feature | Description |
|---------|-------------|
| 🔒 **Escrow Protection** | Funds held in smart contract until milestones are approved |
| ⚡ **Instant Releases** | Yellow Network enables zero-gas, instant milestone payments |
| 🔗 **Cross-Chain** | LI.FI routes payments from any chain to any chain |
| 🏷️ **ENS Support** | Send to `alice.eth` instead of `0x742d35...` |
| 📊 **Real-Time Feed** | Live transaction tracking with gas savings counter |
| 💝 **Tipping** | Send appreciation tips instantly |

## 🏗️ How It Works

```
1. CLIENT creates invoice → ENS name + milestones + total amount
2. CLIENT funds escrow → Pay from ANY chain (LI.FI handles routing)
3. FREELANCER submits milestone → Marks work as complete
4. CLIENT approves milestone → Yellow releases payment INSTANTLY
5. FREELANCER cashes out → Bridge to preferred chain via LI.FI
```

## 🛠️ Tech Stack

### Smart Contracts
- **Solidity 0.8.24** — Modern Solidity with all optimizations
- **Foundry** — Testing & deployment framework
- **OpenZeppelin** — Battle-tested contract libraries

### Frontend
- **Next.js 15** — React framework with App Router
- **TypeScript** — Type-safe development
- **Tailwind CSS** — Utility-first styling
- **RainbowKit + wagmi** — Wallet connection & chain management

### Integrations
- **Yellow Network SDK** — Session-based instant off-chain payments
- **LI.FI SDK** — Cross-chain routing & bridging
- **ENS** — Human-readable identity resolution

## 🎯 Prize Tracks

### Yellow Network
- ✅ Session-based instant payments
- ✅ Zero-gas milestone releases
- ✅ Batched settlement on-chain
- ✅ Real-time gas savings tracking

### LI.FI AI Smart App
- ✅ Cross-chain payment execution
- ✅ Automatic route optimization
- ✅ Multi-chain deposit support
- ✅ Multi-chain cashout support

### LI.FI Composer
- ✅ Multi-step payment workflows
- ✅ Bridge → Deposit → Escrow flow
- ✅ Settle → Bridge → Receive flow

## 📋 Contract Addresses

| Network | Contract | Address |
|---------|----------|---------|
| Base Sepolia | GiggyPayEscrow | `0x_DEPLOYED_ADDRESS` |
| Base Sepolia | USDC | `0x036CbD53842c5426634e7929541eC2318f3dCF7e` |

## 🚀 Live Demo

**[https://giggypay.vercel.app](https://giggypay.vercel.app)**

## 🏃 Run Locally

### Prerequisites
- Node.js 20+
- npm or yarn
- MetaMask or any EVM wallet

### Setup

```bash
# Clone the repo
git clone https://github.com/your-username/giggypay.git
cd giggypay

# Install frontend dependencies
cd frontend
npm install

# Create environment file
cp .env.example .env.local
# Edit .env.local with your values

# Run development server
npm run dev
```

Open [http://localhost:3000](http://localhost:3000)

### Smart Contracts (requires Foundry)

```bash
cd contracts

# Install dependencies
forge install

# Run tests
forge test

# Deploy to Base Sepolia
forge script script/Deploy.s.sol --rpc-url https://base-sepolia.publicnode.com \
  --private-key YOUR_PRIVATE_KEY --broadcast
```

## 📁 Project Structure

```
giggypay/
├── contracts/              # Solidity smart contracts
│   ├── src/               # Contract source files
│   ├── test/              # Foundry tests
│   └── script/            # Deployment scripts
│
├── frontend/              # Next.js application
│   ├── src/
│   │   ├── app/          # Pages (client, freelancer)
│   │   ├── components/   # React components
│   │   ├── hooks/        # Custom hooks (Yellow, LI.FI, ENS)
│   │   ├── context/      # Global state management
│   │   ├── config/       # Chain & contract configs
│   │   └── utils/        # Helper functions
│   └── package.json
│
└── README.md
```

## 🔮 Future Roadmap

- [ ] Multi-sig escrow for team projects
- [ ] Recurring payment subscriptions
- [ ] Dispute resolution mechanism
- [ ] Mobile app (React Native)
- [ ] Fiat on/off ramps

## 👥 Team

- **Your Name** — Full Stack Developer

## 📄 License

MIT License — feel free to fork and build upon it!

---

**Built with ❤️ for the hackathon**

*GiggyPay — The payment rail freelancers actually need.*
