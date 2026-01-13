require('@nomiclabs/hardhat-waffle');
require('@nomiclabs/hardhat-etherscan');
require('hardhat-gas-reporter');
require('solidity-coverage');
require('dotenv').config();

// task("accounts", "Prints the list of accounts", async (taskArgs, hre) => {
//   const accounts = await hre.ethers.getSigners();
//   for (const account of accounts) {
//     console.log("account.address", account.address);
//   }
// });
const networkName = 'ARBI';

module.exports = {
  defaultNetwork: networkName,
  networks: {
    hardhat: {
      allowUnlimitedContractSize: true,

      forking: {
        url: process.env.MAIN_ARBI_URL,
        blockNumber: 223419373,
      },
    },
    ETH: {
      url: process.env.MAIN_ETH_URL,
      accounts: [process.env.MAIN_PKEY],
    },
    POLYGON: {
      allowUnlimitedContractSize: true,
      url: process.env.MAIN_POLYGON_URL,
      accounts: [process.env.MAIN_PKEY],
      gasPrice: 300000000000,
    },
    BNB: {
      url: process.env.MAIN_BNB_URL,
      accounts: [process.env.MAIN_PKEY],
    },
    ARBI: {
      url: process.env.MAIN_ARBI_URL,
      accounts: [process.env.MAIN_PKEY],
    },
    FANTOM: {
      url: process.env.MAIN_FANTOM_URL,
      accounts: [process.env.MAIN_PKEY],
    },
    KAVA: {
      url: process.env.MAIN_KAVA_URL,
      accounts: [process.env.MAIN_PKEY],
      gasPrice: 1000000000,
    },
    AVAX: {
      url: process.env.MAIN_AVAX_URL,
      accounts: [process.env.MAIN_PKEY],
    },
    OP: {
      url: process.env.MAIN_OP_URL,
      accounts: [process.env.MAIN_PKEY],
    },
    AURORA: {
      url: process.env.MAIN_AURORA_URL,
      accounts: [process.env.MAIN_PKEY],
    },
    GNOSIS: {
      url: process.env.MAIN_GNOSIS_URL,
      accounts: [process.env.MAIN_PKEY],
    },
    KLAY: {
      url: process.env.MAIN_KLAY_URL,
      accounts: [process.env.MAIN_PKEY],
      gasPrice: 50000000000,
    },
    LINEA: {
      url: process.env.MAIN_LINEA_URL,
      accounts: [process.env.MAIN_PKEY],
    },
    ZKEVM: {
      url: process.env.MAIN_ZKEVM_URL,
      accounts: [process.env.MAIN_PKEY],
    },
    BASE: {
      url: process.env.MAIN_BASE_URL,
      accounts: [process.env.MAIN_PKEY],
    },
  },
  solidity: {
    compilers: [
      {
        version: '0.6.12',
        settings: {
          optimizer: {
            enabled: true,
            runs: 200,
          },
        },
      },
      {
        version: '0.8.17',
        settings: {
          optimizer: {
            enabled: true,
            runs: 200,
          },
        },
      },
    ],
  },
  paths: {
    sources: './contracts',
    tests: './test',
    cache: './cache',
    artifacts: './artifacts',
  },
  mocha: {
    timeout: 100000,
  },

  gasReporter: {
    enabled: true,
    currency: 'USD',
    gasPrice: 15,
    token: 'ETH',
    coinmarketcap: process.env.COIN_MARKET_CAP_API,
  },
  etherscan: {
    apiKey: process.env[networkName + '_APIKEY'],
  },
};
