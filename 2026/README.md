# PositionBook

Each NFT represents one fixed-collateral loan. The borrower chooses 1 to 20 percent simple annual interest. A single stability sponsor deposits credit to cover whole liquidations. Redemption burns principal at the posted price on a healthy position.

**Unaudited educational build. Use a disposable Anvil chain only.**

## Run locally

Use Bash with Git, Make and Foundry. The CI target is Foundry 1.11.0 and solc 0.8.39. Run these commands from the directory containing this README.

```sh
make deps
make check
make demo
forge test --gas-report
forge coverage
```

Run `anvil` in a second terminal on its default port. Use `make local` to send the demonstration transactions from its first unlocked account. The demo creates a fresh deployment on each run. Never point it at a public endpoint.

## Architecture

```mermaid
flowchart LR
  User --> PositionBook
  PositionBook --> Accounting["Principal and time"]
  Accounting --> Result["Position debt"]
```

At 5% simple annual interest 100 units accrue five after 365 days. Position ownership follows its NFT.

## Verification

The workflow test executes the scripted scenario and checks resulting balances or state transitions. The fuzz suite runs 1,000 cases. The invariant suite checks the following property after randomized calls.

```solidity
book.principal()==credit.totalSupply()&&book.reserve()<=credit.balanceOf(address(book))
```

See [the walkthrough](docs/GUIDE.md) for call order and the generated interface reference. [Review trust assumptions](SECURITY.md) before adapting any contract.
