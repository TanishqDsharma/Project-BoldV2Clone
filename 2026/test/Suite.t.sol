// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "../src/PositionBook.sol";
import "forge-std/Test.sol";

contract Suite is Test {
    address actor = address(0xA11CE);
    DemoAsset asset;
    PositionBook book;
    Credit credit;

    function setUp() public {
        vm.deal(actor, 100 ether);
        vm.startPrank(actor);
        asset = new DemoAsset();
        book = new PositionBook(asset);
        book.mark(2 ether);
        asset.faucet(actor, 300 ether);
        asset.approve(address(book), 300 ether);
        credit = book.credit();
        credit.approve(address(book), type(uint256).max);
        vm.stopPrank();
    }

    function testWorkflow() public {
        vm.startPrank(actor);
        uint256 id = book.open(100 ether, 100 ether, 500);
        book.fund(100 ether, false);
        vm.warp(block.timestamp + 365 days);
        assertEq(book.debt(id), 105 ether);
        book.mark(1 ether);
        book.liquidate(id);
        assertEq(credit.totalSupply(), 0);
        book.mark(2 ether);
        uint256 next = book.open(100 ether, 100 ether, 500);
        book.redeem(next, 50 ether);
        assertEq(book.principal(), 0);
        vm.stopPrank();
    }

    function testFuzzClose(uint16 r) public {
        vm.startPrank(actor);
        uint256 id = book.open(100 ether, 100 ether, bound(r, 100, 2000));
        book.close(id);
        assertEq(book.balanceOf(actor), 0);
    }

    function invariantAccounting() public view {
        assertTrue(book.principal() == credit.totalSupply() && book.reserve() <= credit.balanceOf(address(book)));
    }
}
