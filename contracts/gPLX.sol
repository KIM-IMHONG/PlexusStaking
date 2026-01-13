pragma solidity ^0.8.17;
pragma experimental ABIEncoderV2;

import "./libraries/ERC20Upgradeable.sol";
import "./libraries/OwnableUpgradeable.sol";
import "./libraries/SafeERC20.sol";
import "./libraries/Initializable.sol";
import "./interfaces/IgPLX.sol";
import "hardhat/console.sol";

interface IPLXDistributor {
    struct UserInfo {
        int256 rewardDebt;
        uint256 totalClaimedPLX;
    }

    function harvest(address user) external;

    function pendingPLX(address user) external view returns (uint256);

    function userInfo(
        address user
    ) external view returns (UserInfo calldata _userInfo);

    function deposit(address user, uint256 amount) external;

    function withdraw(address user, uint256 amount) external;

    function totalPlxDistribute() external view returns (uint256);

    function migrateUser(address user) external;

    function migrateSnapshotUser(address user, uint256 amount) external;
}

interface IPLX {
    function burn(uint256 amount) external;
}

interface IOldgPLX {
    function rawStakedPLXInfo(
        address _user,
        uint8 _period
    ) external view returns (TokenStake memory);
}

contract gPLX is Initializable, ERC20Upgradeable, OwnableUpgradeable {
    using SafeERC20 for IERC20;

    IERC20 public PLX;
    IPLXDistributor public PLXDistributor;
    address public oldContract;
    uint256 startTimestamp;

    event Stake(
        uint256 idx,
        address user,
        uint256 PlxAmount,
        uint256 periodAmount,
        uint8 period,
        uint256 startDay,
        uint256 endDay
    );
    event UnStake(
        uint256[] idxs,
        address user,
        uint256 PlxAmount,
        uint256 periodAmount,
        uint8 period
    );

    mapping(uint8 => uint256) public stakingPeriod;
    mapping(address => mapping(uint8 => uint256[])) public userDaysList;
    mapping(address => mapping(uint8 => TokenStake)) public staked;

    // // Disable some ERC20 features
    /// @notice PLX token transfer is disabled.
    function _beforeTokenTransfer(
        address from,
        address to,
        uint256 amount
    ) internal override {
        super._beforeTokenTransfer(from, to, amount);
        require(
            from == address(0) || to == address(0),
            "PLXToken: transfer disabled"
        );
    }

    function _mint(address account, uint256 amount) internal override {
        PLXDistributor.deposit(account, amount);
        super._mint(account, amount);
    }

    function _burn(address account, uint256 amount) internal override {
        PLXDistributor.withdraw(account, amount);
        super._burn(account, amount);
    }

    function _calculmonth(uint256 _num) internal pure returns (uint256) {
        return _num * 30 days;
    }

    function setPLXDistributor(
        IPLXDistributor _distributor
    ) external onlyOwner {
        PLXDistributor = _distributor;
    }

    function init(
        IERC20 _PLX,
        IPLXDistributor _PLXDistributor,
        address _oldContract,
        uint256 startTime
    ) public initializer {
        __ERC20_init("gPLX", "gPLX");
        __Ownable_init();
        PLX = _PLX;
        oldContract = _oldContract;
        PLXDistributor = _PLXDistributor;
        startTimestamp = startTime;
        stakingPeriod[0] = _calculmonth(2);
        stakingPeriod[1] = _calculmonth(4);
        stakingPeriod[2] = _calculmonth(8);
        stakingPeriod[3] = _calculmonth(12);
        stakingPeriod[4] = _calculmonth(24);
    }

    function migrate(address[] memory _user) external onlyOwner {
        for (uint i; i < _user.length; i++) {
            for (uint8 _period; _period <= 4; _period++) {
                uint256 period = stakingPeriod[_period];
                TokenStake memory tokenStake = IOldgPLX(oldContract)
                    .rawStakedPLXInfo(_user[i], _period);
                uint256 length = tokenStake.stakingList.length;
                if (length > 0) {
                    TokenStake storage userTokenStake = staked[_user[i]][
                        _period
                    ];
                    userTokenStake.startIdx = tokenStake.startIdx;
                    userTokenStake.unstakebleAmount = tokenStake
                        .unstakebleAmount;

                    for (uint j = 0; j < length; j++) {
                        userTokenStake.stakingList.push(
                            tokenStake.stakingList[j]
                        );
                        userDaysList[_user[i]][_period].push(
                            tokenStake.stakingList[j].startTime
                        );
                        uint256 amount = tokenStake.stakingList[j].plxAmount;
                        if (amount > 0) {
                            super._mint(
                                _user[i],
                                getPeriodAmount(_period, amount)
                            );
                        }
                    }
                }
            }
            PLXDistributor.migrateUser(_user[i]);
        }
    }

    function migrateSnapshotUser(address[] memory _user) external onlyOwner {
        for (uint i; i < _user.length; i++) {
            uint256 removeAmount = 0;
            for (uint8 _period; _period <= 4; _period++) {
                uint256 period = stakingPeriod[_period];
                TokenStake memory tokenStake = IOldgPLX(oldContract)
                    .rawStakedPLXInfo(_user[i], _period);
                uint256 length = tokenStake.stakingList.length;

                if (length > 0) {
                    TokenStake storage userTokenStake = staked[_user[i]][
                        _period
                    ];

                    userTokenStake.startIdx = tokenStake.startIdx;
                    userTokenStake.unstakebleAmount = tokenStake
                        .unstakebleAmount;

                    for (uint j = 0; j < length; j++) {
                        if (tokenStake.stakingList[j].startTime > 1717291916) {
                            removeAmount += getPeriodAmount(
                                _period,
                                tokenStake.stakingList[j].plxAmount
                            );
                        } else {
                            userTokenStake.stakingList.push(
                                tokenStake.stakingList[j]
                            );
                            userDaysList[_user[i]][_period].push(
                                tokenStake.stakingList[j].startTime
                            );
                            uint256 amount = tokenStake
                                .stakingList[j]
                                .plxAmount;
                            if (amount > 0) {
                                super._mint(
                                    _user[i],
                                    getPeriodAmount(_period, amount)
                                );
                            }
                        }
                    }
                }
            }
            PLXDistributor.migrateSnapshotUser(_user[i], removeAmount);
        }
    }

    function staking(uint256 amount, uint8 _period) external {
        require(block.timestamp >= startTimestamp);
        uint256 period = stakingPeriod[_period];
        require(period != 0, "invalid period");
        require(amount > 0, "Mint amount is zero");
        uint256 endDay = block.timestamp + period;
        PLX.safeTransferFrom(msg.sender, address(this), amount);
        userDaysList[msg.sender][_period].push(block.timestamp);
        TokenStake storage tokenStake = staked[msg.sender][_period];
        tokenStake.stakingList.push(
            TokenStakingList({
                plxAmount: amount,
                startTime: block.timestamp,
                endDay: endDay
            })
        );
        uint256 stakingAmount = getPeriodAmount(_period, amount);

        _mint(msg.sender, stakingAmount);
        emit Stake(
            tokenStake.stakingList.length - 1,
            msg.sender,
            amount,
            stakingAmount,
            _period,
            block.timestamp,
            endDay
        );
    }

    function unstaking(uint8 _period) external {
        uint256 period = stakingPeriod[_period];
        require(period != 0, "Invalid period");
        TokenStake storage tokenStake = staked[msg.sender][_period];
        uint256 startIdx = tokenStake.startIdx;
        uint256 plxAmount = tokenStake.stakingList[startIdx].plxAmount;
        require(
            tokenStake.stakingList[startIdx].endDay < block.timestamp,
            "The staking period has not ended."
        );
        require(plxAmount > 0, "There is no quantity available for unstaking.");
        PLX.safeTransfer(msg.sender, plxAmount);
        tokenStake.stakingList[startIdx].plxAmount = 0;
        uint256[] memory idxs = new uint256[](1);
        idxs[0] = startIdx;
        uint256 periodAmount = getPeriodAmount(_period, plxAmount);
        emit UnStake(idxs, msg.sender, plxAmount, periodAmount, _period);
        _burn(msg.sender, periodAmount);
        tokenStake.startIdx += 1;
    }

    function unStakeAll(uint8 _period) external {
        uint256 period = stakingPeriod[_period];
        require(period != 0, "Invalid period");
        TokenStake storage tokenStake = staked[msg.sender][_period];
        uint256[] memory idxs = _updateTokenStakedList(tokenStake);
        uint256 amount = tokenStake.unstakebleAmount;
        require(amount > 0, "Unstakeble amount is zero");
        tokenStake.unstakebleAmount = 0;

        PLX.safeTransfer(msg.sender, amount);
        uint256 periodAmount = getPeriodAmount(_period, amount);
        emit UnStake(idxs, msg.sender, amount, periodAmount, _period);
        _burn(msg.sender, periodAmount);
    }

    function unStakingForAllPeriod() external {
        uint256 totalPLXAmount = 0;
        uint256 totalgPLXAmount = 0;
        for (uint8 i = 0; i <= 4; i++) {
            TokenStake storage tokenStake = staked[msg.sender][i];
            uint256[] memory idxs = _updateTokenStakedList(tokenStake);
            uint256 amount = tokenStake.unstakebleAmount;
            if (amount > 0) {
                tokenStake.unstakebleAmount = 0;
                totalPLXAmount = totalPLXAmount + amount;
                uint256 periodAmount = getPeriodAmount(i, amount);
                totalgPLXAmount = totalgPLXAmount + periodAmount;
                emit UnStake(idxs, msg.sender, amount, periodAmount, i);
            }
        }
        require(
            totalPLXAmount > 0 && totalgPLXAmount > 0,
            "UnstakebleAMount is zero"
        );
        PLX.safeTransfer(msg.sender, totalPLXAmount);
        _burn(msg.sender, totalgPLXAmount);
    }

    function unStakePenaltyAmount(
        address user,
        uint8 _period
    ) external view returns (uint256 penaltyAmount, uint256 burnedAmount) {
        uint256 period = stakingPeriod[_period];
        uint256 startIdx = staked[user][_period].startIdx;
        TokenStakingList[] memory tokenStake = staked[user][_period]
            .stakingList;

        uint256 plxAmount = tokenStake[startIdx].plxAmount;
        uint256 afterStakingDay = block.timestamp -
            staked[user][_period].stakingList[startIdx].startTime;
        penaltyAmount = (plxAmount * afterStakingDay) / period;
        burnedAmount = plxAmount - penaltyAmount;
    }

    function unstakeWithPenalty(uint8 _period) external returns (uint256) {
        uint256 period = stakingPeriod[_period];
        require(period != 0, "Invalid period");

        TokenStakingList[] storage tokenStakingList = staked[msg.sender][
            _period
        ].stakingList;

        uint256 idx = staked[msg.sender][_period].startIdx;
        uint256 transferAmount = 0;
        uint256 burnedAmount = 0;
        uint256 plxAmount = tokenStakingList[idx].plxAmount;
        uint256 afterStakingDay = 0;

        afterStakingDay = block.timestamp - tokenStakingList[idx].startTime;
        transferAmount = (plxAmount * afterStakingDay) / period;
        burnedAmount = plxAmount - transferAmount;
        uint256 periodAmount = getPeriodAmount(_period, plxAmount);
        _burn(msg.sender, periodAmount);
        IPLX(address(PLX)).burn(burnedAmount);
        PLX.safeTransfer(msg.sender, transferAmount);
        uint256[] memory idxs = new uint256[](1);
        idxs[0] = idx;
        tokenStakingList[idx].plxAmount = 0;
        emit UnStake(idxs, msg.sender, plxAmount, periodAmount, _period);
        staked[msg.sender][_period].startIdx = idx + 1;
        return burnedAmount;
    }

    function _updateTokenStakedList(
        TokenStake storage tokenStake
    ) internal returns (uint256[] memory) {
        uint256 startIdx = tokenStake.startIdx;
        uint256 endIdx = tokenStake.stakingList.length;
        TokenStakingList[] storage stakingList = tokenStake.stakingList;
        uint256 i = startIdx;
        uint256 newUnstakebleAmount = 0;
        uint256 currentDay = block.timestamp;
        for (; i < endIdx; i++) {
            if (currentDay <= stakingList[i].endDay) {
                break;
            }
        }
        endIdx = i;
        uint256[] memory idxs = new uint256[](endIdx - startIdx);
        for (i = startIdx; i < endIdx; ++i) {
            newUnstakebleAmount += stakingList[i].plxAmount;
            stakingList[i].plxAmount = 0;
            idxs[i - startIdx] = i;
        }
        tokenStake.unstakebleAmount += newUnstakebleAmount;

        tokenStake.startIdx = i;
        return idxs;
    }

    function stakedPLXInfo(
        address user,
        uint8 _period
    )
        external
        view
        returns (
            uint256 unStakebleAmount,
            uint256 totalStakedAmount,
            uint256[] memory startDays,
            uint256[] memory stakedAmounts,
            uint256[] memory endDays
        )
    {
        TokenStake memory tokenStake = staked[user][_period];
        unStakebleAmount = tokenStake.unstakebleAmount;
        uint256 startIdx = tokenStake.startIdx;
        uint256 idxLength = tokenStake.stakingList.length;
        TokenStakingList[] memory tokenStakingList = tokenStake.stakingList;
        uint256 i = startIdx;
        uint256 curDay = block.timestamp;
        for (; i < idxLength; ++i) {
            if (curDay > tokenStakingList[i].endDay) {
                unStakebleAmount += tokenStakingList[i].plxAmount;
            } else {
                break;
            }
        }

        totalStakedAmount = unStakebleAmount;
        uint256 stakedIdx = i;
        startDays = new uint256[](idxLength - stakedIdx);
        stakedAmounts = new uint256[](idxLength - stakedIdx);
        endDays = new uint256[](idxLength - stakedIdx);
        for (; i < idxLength; ++i) {
            startDays[i - stakedIdx] = tokenStakingList[i].startTime;
            stakedAmounts[i - stakedIdx] = tokenStakingList[i].plxAmount;
            endDays[i - stakedIdx] = tokenStakingList[i].endDay;
            totalStakedAmount += tokenStakingList[i].plxAmount;
        }
    }

    function stakeInfoForallPeriod(
        address user
    )
        external
        view
        returns (uint256 totalUnStakebleAmount, uint256 totalPLXAmount)
    {
        for (uint8 i = 0; i <= 4; i++) {
            TokenStake memory tokenStake = staked[user][i];
            uint256 startIdx = tokenStake.startIdx;
            uint256 endIdx = tokenStake.stakingList.length;
            TokenStakingList[] memory stakingList = tokenStake.stakingList;

            for (uint256 j = startIdx; j < endIdx; j++) {
                if (block.timestamp > stakingList[j].endDay) {
                    totalUnStakebleAmount += stakingList[j].plxAmount;
                    totalPLXAmount += stakingList[j].plxAmount;
                } else {
                    totalPLXAmount += stakingList[j].plxAmount;
                }
            }
        }
    }

    function rawStakedPLXInfo(
        address user,
        uint8 period
    ) external view returns (TokenStake memory tokenStake) {
        tokenStake = staked[user][period];
    }

    function getPeriodAmount(
        uint8 period,
        uint256 amount
    ) internal pure returns (uint256 periodAmount) {
        if (period == 0) {
            periodAmount = amount;
        } else if (period == 1) {
            periodAmount = amount * 2;
        } else if (period == 2) {
            periodAmount = amount * 4;
        } else if (period == 3) {
            periodAmount = amount * 6;
        } else if (period == 4) {
            periodAmount = amount * 12;
        }
    }

    function harvestPlx() public {
        PLXDistributor.harvest(msg.sender);
    }

    function userPlxTotalClaimed(address user) external view returns (uint256) {
        return PLXDistributor.userInfo(user).totalClaimedPLX;
    }

    function userPlxPendingPLX(address user) external view returns (uint256) {
        return PLXDistributor.pendingPLX(user);
    }

    function userPlxPendingAndTotalClaimed(
        address user
    ) external view returns (uint256, uint256) {
        uint256 totalClaimed = PLXDistributor.userInfo(user).totalClaimedPLX;
        uint256 pendingPLX = PLXDistributor.pendingPLX(user);
        return (totalClaimed, pendingPLX);
    }

    function totalPlxDistributeAmount() external view returns (uint256) {
        return PLXDistributor.totalPlxDistribute();
    }
}
