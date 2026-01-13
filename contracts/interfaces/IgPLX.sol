pragma solidity 0.8.17;

struct TokenStakingList {
    uint256 plxAmount;
    uint256 startTime;
    uint256 endDay;
}

struct TokenStake {
    TokenStakingList[] stakingList;
    uint256 startIdx;
    uint256 unstakebleAmount;
}
