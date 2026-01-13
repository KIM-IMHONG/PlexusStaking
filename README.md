# Plexus Staking (gPLX)

<p align="center">
  <img src="https://img.shields.io/badge/Solidity-0.8.17-blue" alt="Solidity"/>
  <img src="https://img.shields.io/badge/Upgradeable-Yes-green" alt="Upgradeable"/>
  <img src="https://img.shields.io/badge/License-MIT-green" alt="License"/>
</p>

## 📖 Overview

기간별 차등 보상을 제공하는 스테이킹 프로토콜입니다. PLX 토큰을 스테이킹하면 기간에 따라 배수가 적용된 거버넌스 토큰(gPLX)을 발행받습니다.

---

## 🎯 Features

- **기간별 차등 보상**: 2개월 ~ 24개월, 최대 12배 보상
- **거버넌스 토큰**: 전송 불가능한 gPLX 토큰
- **조기 인출 패널티**: 경과 시간에 비례한 패널티 적용
- **마이그레이션**: 구버전에서 신버전으로 데이터 이전 지원

---

## 📊 Staking Multiplier

| Period | Duration | Multiplier |
|--------|----------|------------|
| 0 | 2 months | 1x |
| 1 | 4 months | 2x |
| 2 | 8 months | 4x |
| 3 | 12 months | 6x |
| 4 | 24 months | 12x |

---

## 🏗️ Architecture

```
┌──────────────┐      ┌──────────────┐
│     User     │      │     PLX      │
│   (Staker)   │      │    Token     │
└──────┬───────┘      └──────┬───────┘
       │                     │
       │   stake(amount)     │
       ▼                     ▼
┌─────────────────────────────────────┐
│           gPLX.sol                  │
│  ┌─────────────────────────────┐   │
│  │  Period Multiplier Logic    │   │
│  │  - 2mo: 1x  - 12mo: 6x     │   │
│  │  - 4mo: 2x  - 24mo: 12x    │   │
│  │  - 8mo: 4x                  │   │
│  └─────────────────────────────┘   │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│       PLXDistributor.sol            │
│    (Reward Distribution)            │
└─────────────────────────────────────┘
```

---

## 🔧 Core Implementation

### Staking Logic

```solidity
function staking(uint256 amount, uint8 _period) external {
    require(block.timestamp >= startTimestamp);
    uint256 period = stakingPeriod[_period];
    require(period != 0, "invalid period");
    
    uint256 endDay = block.timestamp + period;
    PLX.safeTransferFrom(msg.sender, address(this), amount);
    
    // Store staking info
    TokenStake storage tokenStake = staked[msg.sender][_period];
    tokenStake.stakingList.push(
        TokenStakingList({
            plxAmount: amount,
            startTime: block.timestamp,
            endDay: endDay
        })
    );
    
    // Mint gPLX with period multiplier
    uint256 stakingAmount = getPeriodAmount(_period, amount);
    _mint(msg.sender, stakingAmount);
}
```

### Early Withdrawal Penalty

```solidity
function unstakeWithPenalty(uint8 _period) external returns (uint256) {
    uint256 period = stakingPeriod[_period];
    uint256 plxAmount = tokenStakingList[idx].plxAmount;
    
    // Calculate penalty based on elapsed time
    uint256 afterStakingDay = block.timestamp - tokenStakingList[idx].startTime;
    uint256 transferAmount = (plxAmount * afterStakingDay) / period;
    uint256 burnedAmount = plxAmount - transferAmount;
    
    // Burn penalty amount
    IPLX(address(PLX)).burn(burnedAmount);
    PLX.safeTransfer(msg.sender, transferAmount);
    
    return burnedAmount;
}
```

---

## 📁 Project Structure

```
contracts/
├── gPLX.sol              # Main staking contract
├── PLXDistributor.sol    # Reward distribution
├── Plexus.sol            # PLX token
├── interfaces/
│   └── IgPLX.sol         # Interface
└── libraries/
    ├── ERC20Upgradeable.sol
    ├── OwnableUpgradeable.sol
    └── SafeERC20.sol
```

---

## 🔒 Security Features

- ✅ **Transfer Disabled**: gPLX는 전송 불가 (거버넌스 전용)
- ✅ **Upgradeable**: OpenZeppelin Upgradeable 패턴
- ✅ **Migration Support**: 안전한 데이터 마이그레이션

---

## 🚀 Getting Started

```bash
# Install
yarn install

# Compile
npx hardhat compile

# Test
npx hardhat test

# Deploy
npx hardhat run scripts/deploy.js --network <network>
```

---

## 📝 License

MIT License

---

## 👤 Author

**Daniel Kim (김임홍)**
- Email: daniel.kiming@gmail.com
- GitHub: [@KIM-IMHONG](https://github.com/KIM-IMHONG)
