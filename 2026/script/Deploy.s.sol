// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "../src/PositionBook.sol";
import "forge-std/Script.sol";

contract Deploy is Script {
    function run() external {
        address actor = msg.sender;
        vm.startBroadcast(actor);
        DemoAsset asset = new DemoAsset();
        PositionBook book = new PositionBook(asset);
        book.mark(2 ether);
        asset.faucet(actor, 300 ether);
        asset.approve(address(book), 300 ether);
        Credit credit = book.credit();
        credit.approve(address(book), type(uint256).max);
        vm.stopBroadcast();
    }
}

contract LocalDemo is Script {
    function run() external {
        address actor = msg.sender;
        vm.startBroadcast(actor);
        DemoAsset asset = new DemoAsset();
        PositionBook book = new PositionBook(asset);
        book.mark(2 ether);
        asset.faucet(actor, 300 ether);
        asset.approve(address(book), 300 ether);
        Credit credit = book.credit();
        credit.approve(address(book), type(uint256).max);
        uint256 id = book.open(100 ether, 100 ether, 500);
        book.fund(100 ether, false);
        vm.stopBroadcast();
    }
}
