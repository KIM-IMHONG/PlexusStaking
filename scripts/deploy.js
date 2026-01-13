const hre = require('hardhat');

//Dev Test : 0x0Bb989a2593E7513B44ae408F1e3191E0183b20a

async function main() {
  const Lock = await hre.ethers.getContractFactory('gPLX');
  // matic
  const lock = await Lock.deploy();

  //klay
  // const lock = await Lock.deploy(
  //   '0x96e5cFDeb081CFDe5cC814b8a1ca47D0DfE4A875',
  //   '0x41C97E4A5d547283ae4699C86E1AE66d27de83C1'
  // );

  await lock.deployed();

  console.log(`deployed to ${lock.address}`);
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
