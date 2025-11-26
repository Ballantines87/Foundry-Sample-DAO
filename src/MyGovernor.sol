// SPDX-License-Identifier: MIT
// Compatible with OpenZeppelin Contracts ^5.5.0
pragma solidity ^0.8.27;

// the Governor contract is the main contract
/* - it has/keeps a _proposals mapping of all the proposals (n.d.r. ProposalCore struct)
   - each proposal has voteStart, a voteEnd and a bool executed and bool canceled
   - every single time a proposal is submitted, the _proposals mapping inside the Governor contract gets updated
   - it has a steate function -> which tells us if a proposal has passed, based of the _proposals mapping 
   - there are functions... check them out

   - propose() is one of the main functions we have: it has arguments i) targets -> which is a list/array of the different contracts' addresses to make a transaction to ii) values -> which is gonna be a list/array of values to send to each respective target iii) calldata -> is gonna be the array/list of bytes data that we're going to send with each transaction (and now we know, after learning about function selectors, function signatures, etc... that this calldata allows us to CALL ANY function and SEND ANY data - to the target - that we want, making this completely modular) iv) and then just a description (e.g. "proposal to send money to Danny")
   // e.g. example arguments could be propose([0x<linkaddress>], [0], [0x<transfer_function_selector><data_encode_for_transferring_some_link)], ["proposal to send money to Danny"]) -> this is how we can propose ANY transaction for our DAO to do and send proposals

   - execute() is another important function: the inputs are the same as the propose() function's arguments, the only difference being a bytes32 descriptionHash, which is simply the encrypted description. -> this function is called once a proposal has passed to actually send that proposal

   - _castVote() is also very important
*/
import {Governor, IGovernor} from "@openzeppelin/contracts/governance/Governor.sol";

// This is an extension for a simple "counting mechanism" for the votes against, for, abstained
import {GovernorCountingSimple} from "@openzeppelin/contracts/governance/extensions/GovernorCountingSimple.sol";

// This is also just an extension to add stuff like voting, voting period, voting threshold, etc...
import {GovernorSettings} from "@openzeppelin/contracts/governance/extensions/GovernorSettings.sol";
import {GovernorTimelockControl} from "@openzeppelin/contracts/governance/extensions/GovernorTimelockControl.sol";

// GovernorVotes is an extension which explains how votes are done (e.g. via number of ERC20 tokens held as voting weight)
import {GovernorVotes} from "@openzeppelin/contracts/governance/extensions/GovernorVotes.sol";

// this is an extension for token weight extranction
import {GovernorVotesQuorumFraction} from "@openzeppelin/contracts/governance/extensions/GovernorVotesQuorumFraction.sol";
import {IVotes} from "@openzeppelin/contracts/governance/utils/IVotes.sol";

// everyt single DAO should 100% have this Time Lock Controller -> by using this model, it means the proposal will operated by the TimeLockController and not by the Governor -> therefore the asets and permissions must be attached to the TimeLockController (so the Timelock is gonna OWN the Governor): anytime our Governor Contract votes on something and says "okay this proposal has passed", the Timelock will say "Okay, cool but you have to wait x days" -> you can't xectue without some delay -> and it's really important to have this because, if a DAO votes on something that a lot of people in the DAO hate, then it gives them time to get out of the DAO before they get steamrolled, if you will.
import {TimelockController} from "@openzeppelin/contracts/governance/TimelockController.sol";

contract MyGovernor is
    Governor,
    GovernorSettings,
    GovernorCountingSimple,
    GovernorVotes,
    GovernorVotesQuorumFraction,
    GovernorTimelockControl
{
    constructor(
        IVotes _token,
        TimelockController _timelock
    )
        Governor("MyGovernor")
        GovernorSettings(7200 /* 1 day */, 50400 /* 1 week */, 0)
        GovernorVotes(_token)
        GovernorVotesQuorumFraction(4)
        GovernorTimelockControl(_timelock)
    {}

    // The following functions are overrides required by Solidity.

    function state(
        uint256 proposalId
    )
        public
        view
        override(Governor, GovernorTimelockControl)
        returns (ProposalState)
    {
        return super.state(proposalId);
    }

    function proposalNeedsQueuing(
        uint256 proposalId
    ) public view override(Governor, GovernorTimelockControl) returns (bool) {
        return super.proposalNeedsQueuing(proposalId);
    }

    function proposalThreshold()
        public
        view
        override(Governor, GovernorSettings)
        returns (uint256)
    {
        return super.proposalThreshold();
    }

    function _queueOperations(
        uint256 proposalId,
        address[] memory targets,
        uint256[] memory values,
        bytes[] memory calldatas,
        bytes32 descriptionHash
    ) internal override(Governor, GovernorTimelockControl) returns (uint48) {
        return
            super._queueOperations(
                proposalId,
                targets,
                values,
                calldatas,
                descriptionHash
            );
    }

    function _executeOperations(
        uint256 proposalId,
        address[] memory targets,
        uint256[] memory values,
        bytes[] memory calldatas,
        bytes32 descriptionHash
    ) internal override(Governor, GovernorTimelockControl) {
        super._executeOperations(
            proposalId,
            targets,
            values,
            calldatas,
            descriptionHash
        );
    }

    function _cancel(
        address[] memory targets,
        uint256[] memory values,
        bytes[] memory calldatas,
        bytes32 descriptionHash
    ) internal override(Governor, GovernorTimelockControl) returns (uint256) {
        return super._cancel(targets, values, calldatas, descriptionHash);
    }

    function _executor()
        internal
        view
        override(Governor, GovernorTimelockControl)
        returns (address)
    {
        return super._executor();
    }
}
