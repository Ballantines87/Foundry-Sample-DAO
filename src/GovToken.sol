// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/* Layout of the contract file: */
// version
// imports
// interfaces, libraries, contract

// Inside Contract:
// Errors
// Type declarations
// State variables
// Events
// Modifiers
// Functions

// Layout of Functions:
// constructor
// receive function (if exists)
// fallback function (if exists)
// external
// public
// internal
// private
// view & pure functions

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

// ERC20Permit -> allows to sign a transaction WITHOUT sending it and then letting somebody else send the transaction
import {ERC20Permit} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";

// This ERC20Votes:
/* 
    1. keeps a history (snapshots) of each account's voting power
    2. allows to use a delegate function on our tokens -> e.g. you hold onto your token, but can still delegate the voting rights of the tokens to somebody else
*/
import {ERC20Votes} from "../lib/openzeppelin-contracts/contracts/token/ERC20/extensions/ERC20Votes.sol";

import {Nonces} from "@openzeppelin/contracts/utils/Nonces.sol";

contract GovToken is ERC20, ERC20Permit, ERC20Votes {
    constructor() ERC20("MyToken", "MTK") ERC20Permit("MyToken") {}

    // N.B: obviously this HAS TO BE CORRECTED -> you don't want ANYONE to be able to mint! Right now we've just added this for testing
    function mint(address to, uint256 amount) public {
        _mint(to, amount);
    }

    // NEW OZ v5 override pattern
    // Only ERC20Votes overrides _update, so we override only that
    function _update(
        address from,
        address to,
        uint256 value
    ) internal override(ERC20, ERC20Votes) {
        super._update(from, to, value);
    }

    // OZ v5 requires explicit override of Nonces (inherited twice)
    function nonces(
        address owner
    ) public view override(ERC20Permit, Nonces) returns (uint256) {
        return super.nonces(owner);
    }

    // ERC20Votes no longer requires overriding _afterTokenTransfer, _mint, _burn
}
