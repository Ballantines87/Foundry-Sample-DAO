// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {TimelockController} from "@openzeppelin/contracts/governance/TimelockController.sol";

contract TimeLock is TimelockController {
    // minDelay is how long you have to wait before executing
    // proposers is the list of addresses that can propose
    // executors is the list of addresses that can execute
    constructor(
        uint256 minDelay,
        address[] memory proposers,
        address[] memory executors
    )
        TimelockController(
            minDelay,
            proposers,
            executors,
            msg
                .sender /* we need to give an admin at first -> so that we can eventually move the TimelockController admin so that only the DAO can do anything with the TimelockController */
        )
    {}
}
