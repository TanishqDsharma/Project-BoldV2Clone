# Local walkthrough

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

## Interface notes

@notice Each NFT represents one fixed-collateral loan. The borrower chooses 1 to 20 percent simple annual interest. A single stability sponsor deposits credit to cover whole liquidations. Redemption burns principal at the posted price on a healthy position.
@notice Local demonstration asset. Anyone can mint, so never use it as live collateral.
contract DemoAsset is ERC20 {
@notice Create test balances in base units.

- function faucet(address to, uint256 n) external {
@notice The creating engine is the only issuer and settlement authority.
contract Credit is ERC20 {
@notice Issue principal or capitalized interest.

- function issue(address to, uint256 n) external {
@notice Settle only the payer selected by the engine's repayment flow.

- function settle(address from, uint256 n) external {
contract PositionBook is ERC721, Ownable {
@notice Publish local collateral price in 18-decimal units.

- function mark(uint256 value) external onlyOwner {

- function _fresh() private view {
@notice Return principal plus unpaid simple interest accrued since opening.

- function debt(uint256 id) public view returns (uint256) {
@notice Create an NFT position with at least 150 percent initial backing.

- function open(uint256 n, uint256 borrowed, uint256 bps) external returns (uint256 id) {
@notice Repay principal in credit and interest in collateral at the current price.

- function close(uint256 id) external {

- function _remove(uint256 id) private {
@notice Deposit or withdraw the sponsor's stability capital.

- function fund(uint256 n, bool withdraw) external {
@notice Offset a whole distressed loan. Unpaid interest is waived during liquidation.

- function liquidate(uint256 id) external {
@notice Redeem the full principal of a healthy loan. Pay accrued interest to the sponsor.

- function redeem(uint256 id, uint256 minOut) external {

## Reproduce measurements

Run forge snapshot to refresh .gas-snapshot. Compare numbers only with the same compiler, optimizer and test inputs. Use forge test -vvvv for per-call event and balance traces.
