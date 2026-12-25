// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
/// @notice Each NFT represents one fixed-collateral loan. The borrower chooses 1 to 20 percent simple annual interest. A single stability sponsor deposits credit to cover whole liquidations. Redemption burns principal at the posted price on a healthy position.
/// @notice Local demonstration asset. Anyone can mint, so never use it as live collateral.

contract DemoAsset is ERC20 {
    constructor() ERC20("Demo", "DEMO") {}
    /// @notice Create test balances in base units.

    function faucet(address to, uint256 n) external {
        _mint(to, n);
    }
}
/// @notice The creating engine is the only issuer and settlement authority.

contract Credit is ERC20 {
    address private immutable engine = msg.sender;

    constructor() ERC20("Credit", "CRD") {}
    /// @notice Issue principal or capitalized interest.

    function issue(address to, uint256 n) external {
        require(msg.sender == engine);
        _mint(to, n);
    }
    /// @notice Settle only the payer selected by the engine's repayment flow.

    function settle(address from, uint256 n) external {
        require(msg.sender == engine);
        _burn(from, n);
    }
}

contract PositionBook is ERC721, Ownable {
    using SafeERC20 for IERC20;

    struct Loan {
        uint256 collateral;
        uint256 principal;
        uint256 opened;
        uint256 rate;
    }

    mapping(uint256 => Loan) public loans;
    IERC20 public immutable backing;
    Credit public immutable credit = new Credit();
    uint256 public count;
    uint256 public price;
    uint256 public timestamp;
    uint256 public principal;
    uint256 public reserve;
    address public immutable sponsor;

    event Opened(uint256 indexed id, uint256 collateral, uint256 borrowed, uint256 rate);
    event Closed(uint256 indexed id, bool liquidation);

    constructor(IERC20 asset) ERC721("Position", "POS") Ownable(msg.sender) {
        backing = asset;
        sponsor = msg.sender;
    }
    /// @notice Publish local collateral price in 18-decimal units.

    function mark(uint256 value) external onlyOwner {
        require(value > 0);
        price = value;
        timestamp = block.timestamp;
    }

    function _fresh() private view {
        require(price > 0 && block.timestamp <= timestamp + 1 hours);
    }
    /// @notice Return principal plus unpaid simple interest accrued since opening.

    function debt(uint256 id) public view returns (uint256) {
        Loan memory l = loans[id];
        return l.principal + l.principal * l.rate * (block.timestamp - l.opened) / (365 days * 10000);
    }
    /// @notice Create an NFT position with at least 150 percent initial backing.

    function open(uint256 n, uint256 borrowed, uint256 bps) external returns (uint256 id) {
        _fresh();
        require(bps >= 100 && bps <= 2000 && borrowed > 0 && n * price >= borrowed * 1.5 ether);
        backing.safeTransferFrom(msg.sender, address(this), n);
        id = ++count;
        loans[id] = Loan(n, borrowed, block.timestamp, bps);
        principal += borrowed;
        _mint(msg.sender, id);
        credit.issue(msg.sender, borrowed);
        emit Opened(id, n, borrowed, bps);
    }
    /// @notice Repay principal in credit and interest in collateral at the current price.

    function close(uint256 id) external {
        _fresh();
        require(ownerOf(id) == msg.sender);
        Loan memory l = loans[id];
        uint256 fee = (debt(id) - l.principal) * 1 ether / price;
        _remove(id);
        credit.settle(msg.sender, l.principal);
        backing.safeTransfer(sponsor, fee);
        backing.safeTransfer(msg.sender, l.collateral - fee);
        emit Closed(id, false);
    }

    function _remove(uint256 id) private {
        principal -= loans[id].principal;
        delete loans[id];
        _burn(id);
    }
    /// @notice Deposit or withdraw the sponsor's stability capital.

    function fund(uint256 n, bool withdraw) external {
        require(msg.sender == sponsor);
        if (withdraw) {
            reserve -= n;
            credit.transfer(sponsor, n);
        } else {
            reserve += n;
            credit.transferFrom(sponsor, address(this), n);
        }
    }
    /// @notice Offset a whole distressed loan. Unpaid interest is waived during liquidation.

    function liquidate(uint256 id) external {
        _fresh();
        Loan memory l = loans[id];
        require(l.collateral * price < debt(id) * 1.5 ether);
        address holder = ownerOf(id);
        reserve -= l.principal;
        credit.settle(address(this), l.principal);
        _remove(id);
        uint256 paid = l.principal * 1.05 ether / price;
        if (paid > l.collateral) paid = l.collateral;
        backing.safeTransfer(sponsor, paid);
        backing.safeTransfer(holder, l.collateral - paid);
        emit Closed(id, true);
    }
    /// @notice Redeem the full principal of a healthy loan. Pay accrued interest to the sponsor.

    function redeem(uint256 id, uint256 minOut) external {
        _fresh();
        Loan memory l = loans[id];
        address holder = ownerOf(id);
        require(l.collateral * price >= debt(id) * 1.5 ether);
        uint256 paid = l.principal * 1 ether / price;
        require(paid >= minOut && paid > 0);
        uint256 fee = (debt(id) - l.principal) * 1 ether / price;
        credit.settle(msg.sender, l.principal);
        _remove(id);
        backing.safeTransfer(msg.sender, paid);
        backing.safeTransfer(sponsor, fee);
        backing.safeTransfer(holder, l.collateral - paid - fee);
        emit Closed(id, false);
    }
}
