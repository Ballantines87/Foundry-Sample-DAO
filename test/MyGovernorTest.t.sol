// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, console} from "forge-std/Test.sol";

import {Box} from "../src/Box.sol";
import {GovToken} from "../src/GovToken.sol";
import {MyGovernor} from "../src/MyGovernor.sol";
import {TimeLock} from "../src/TimeLock.sol";

contract Name is Test {
    GovToken govToken;
    Box box;
    MyGovernor governor;
    TimeLock timelock;

    address public USER = makeAddr("USER");
    uint256 public constant INITIAL_AMOUNT = 1e18;
    // 3600 == 1 hour -> delay after a vote passes (execution can only occur 1 hour after the proposal has passed)
    uint256 public constant MIN_DELAY = 3600;
    uint256 public constant VOTING_DELAY = 1; // this is how many blocks till a vote is active

    address[] proposers;
    address[] executors;

    uint256[] values;
    bytes[] calldatas;
    address[] targets;

    function setUp() public {
        govToken = new GovToken();

        govToken.mint(USER, INITIAL_AMOUNT);

        // N.B. Don't forget that, just because you minted govTokens, doesn't mean you have ANY voting power -> so we're calling delegate() here to delegate our tokens' voting power to ourselves (e.g. we have 100 tokens, we're going to delegte those 100 tokens' voting power to ourselves)
        vm.startPrank(USER); // only the user can delegate his tokens voting power to himself
        govToken.delegate(USER);

        timelock = new TimeLock(MIN_DELAY, proposers, executors);
        governor = new MyGovernor(govToken, timelock);

        // Now we have to GRANT SOME ROLES: the timelock actually starts with some DEFAULT ROLES, and we need to grant the governor a whole bunch of roles and we need to REMOVE ourselves as the admin of the timelock (we don't want a single centralized entity to have power over it)

        bytes32 proposerRole = timelock.PROPOSER_ROLE(); // that's a function on the timelock and we'll allow this proposer role to be just the governor -> so, only the governor can propose stuff to the timelock

        bytes32 executorRole = timelock.EXECUTOR_ROLE(); // we're gonna let this be anybody, by setting it to the 0 address

        timelock.grantRole(proposerRole, address(governor)); // here we're granting the proposer role to the governor -> so only the governor can actually propose stuff to the timelock
        timelock.grantRole(executorRole, address(0)); // here we're granting the execturo role to address 0 -> meaning anybody can execute a passed proposal

        vm.stopPrank();

        box = new Box();

        // Now we're gonna transfer ownership of the box to the timelock - so 1) the timelock is owned by the DAO (n.d.r. via box.transferOwnership(address(timelock))) but 2) the DAO ALSO owns the timelock (n.d.r. that is, governor has the proposerRole) - it's kind of this "weird 2-WAY relationship"
        // BUT ... it's the timelock that gets the ultime say on where "stuff goes"
        box.transferOwnership(address(timelock));
    }

    function testCantUpdateBoxWithoutGovernance() public {
        vm.expectRevert(); // N.b. the owner of the box is now the timelock/dao
        box.store(1);
    }

    function testGovernanceUpdatesBox() public {
        uint256 valueToStore = 123;

        // 1) to kick off anything, we first need to propose() something (n.d.r. propose() inside of Governor.sol) -> so we're going to propoe that box updates the store value to 123 -> so we're gonna need all the propose() arguments i) targets ii) values iii) calldatas iv) descriptions

        // i) the target is the address of the box
        targets.push(address(box));

        // ii) in our demo, we don't really care to send any values (we're not gonna send any ETH) -> so we'll leave it as a blank array
        values.push(0);

        // iii) this calldatas argument allows us to make any function call that with want, by - e.g. - using abi.encodeWithSignature o abi.encodeWithSelector (check the Foundry NFT repo -> CallAnything.sol) -> and in this demo we wanna call the store() function inside box -> thus we know the function signature and we can use abi.encodeWithSignature
        bytes memory encodedFunctionCall = abi.encodeWithSignature(
            "store(uint256)",
            valueToStore
        );

        calldatas.push(encodedFunctionCall);

        // iv) description example
        string memory description = "store 123 in Box";

        // 2) ... Now calling the propose() function - to PROPOSE TO THE DAO - with the arguments above -> and it returns a proposal ID -> which we'll need to keep going

        uint256 proposalId = governor.propose(
            targets,
            values,
            calldatas,
            description
        );

        // 2.1) we can even view the state() of this proposal now - N.B. state returns an enum, which we turn into uint256 cause each enum variant is associated with a number
        console.log("Proposal State: ", uint256(governor.state(proposalId)));

        // we're simulating the passage of time here
        vm.warp(block.timestamp + VOTING_DELAY + 1);
        vm.roll(block.number + 1);

        vm.prank(address(timelock));
        box.store(valueToStore);
    }
}
