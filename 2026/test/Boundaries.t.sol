// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "../src/PositionBook.sol";
import "forge-std/Test.sol";

contract Boundaries is Test {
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

    function testBoundaries() public {
        vm.startPrank(actor);
        vm.expectRevert();
        book.mark(0);
        vm.expectRevert();
        book.open(1, 1, 1);
        uint256 id = book.open(100 ether, 100 ether, 500);
        vm.expectRevert();
        book.liquidate(id);
        vm.expectRevert();
        book.redeem(id, 60 ether);
        book.fund(100 ether, false);
        book.fund(100 ether, true);
        book.fund(100 ether, false);
        book.mark(0.5 ether);
        vm.expectRevert();
        book.redeem(id, 1);
        vm.stopPrank();
        vm.expectRevert();
        book.fund(1, false);
        vm.expectRevert();
        book.close(id);
        book.liquidate(id);
        assertEq(book.reserve(), 0);
        vm.expectRevert();
        credit.issue(actor, 1);
        vm.expectRevert();
        credit.settle(actor, 1);
    }
}
