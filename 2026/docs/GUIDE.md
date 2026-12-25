# Position lifecycle

The NFT holder can close the loan. Interest accrues on the original principal without compounding. Settlement converts accrued interest into collateral and transfers it to the sponsor. Borrowed credit remains transferable independently of the NFT.

A redemption burns the entire principal of a healthy position. For distressed loans, liquidation requires a sponsor reserve covering all principal. Interest is waived on liquidation. The sponsor receives at most 105% of principal value and the holder receives the excess. There is no multi-depositor pool or redemption ordering.

## Local walkthrough

Deploy.run initializes the contracts. LocalDemo.run also performs the interactions below. The broadcast sender owns the initial balances and roles. Amounts use base units unless scaled by ether.

~~~solidity

        DemoAsset asset = new DemoAsset();
        PositionBook book = new PositionBook(asset);
        book.mark(2 ether);
        asset.faucet(actor, 300 ether);
        asset.approve(address(book), 300 ether);
        Credit credit = book.credit();
        credit.approve(address(book), type(uint256).max);
        uint256 id = book.open(100 ether, 100 ether, 500);
        book.fund(100 ether, false);

~~~

## Contract reference

### `faucet`

Create test balances in base units.

~~~solidity
function faucet(address to, uint256 n) external
~~~

### `issue`

Issue principal or capitalized interest.

~~~solidity
function issue(address to, uint256 n) external
~~~

### `settle`

Settle only the payer selected by the engine's repayment flow.

~~~solidity
function settle(address from, uint256 n) external
~~~

### `mark`

Publish local collateral price in 18-decimal units.

~~~solidity
function mark(uint256 value) external onlyOwner
~~~

### `debt`

Return principal plus unpaid simple interest accrued since opening.

~~~solidity
function debt(uint256 id) public view returns (uint256)
~~~

### `open`

Create an NFT position with at least 150 percent initial backing.

~~~solidity
function open(uint256 n, uint256 borrowed, uint256 bps) external returns (uint256 id)
~~~

### `close`

Repay principal in credit and interest in collateral at the current price.

~~~solidity
function close(uint256 id) external
~~~

### `fund`

Deposit or withdraw the sponsor's stability capital.

~~~solidity
function fund(uint256 n, bool withdraw) external
~~~

### `liquidate`

Offset a whole distressed loan. Unpaid interest is waived during liquidation.

~~~solidity
function liquidate(uint256 id) external
~~~

### `redeem`

Redeem the full principal of a healthy loan. Pay accrued interest to the sponsor.

~~~solidity
function redeem(uint256 id, uint256 minOut) external
~~~

## Reproduce verification

Use `forge test --match-contract Boundaries -vvvv` for edge cases and `forge test --match-contract Suite` for the complete workflow, fuzz cases and invariants. Run `forge coverage` and inspect the row for `src/PositionBook.sol`. The combined total also includes dependency code. A passing invariant only checks the property written in the test over the generated calls.

Local verification used Forge 1.3.5 and Solidity 0.8.30 with the Cancun EVM and 200 optimizer runs. The configuration targets Solidity 0.8.39. Regenerate gas measurements with `forge snapshot` when changing the compiler.

## Continuous integration configuration

The following workflow is provided for review. It is inactive until installed at `.github/workflows/portfolio.yml` in the repository root.

~~~yaml
name: Portfolio checks
on: [push, pull_request]
permissions:
  contents: read
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          submodules: false
      - uses: foundry-rs/foundry-toolchain@v1
        with:
          version: v1.11.0
      - run: |
          if [ -d 2026 ]; then cd 2026; fi
          make deps check demo
          forge test --gas-report
          forge coverage
~~~
