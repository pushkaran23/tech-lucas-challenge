pragma solidity 0.7.0;

import "./IERC20.sol";
import "./IMintableToken.sol";
import "./IDividends.sol";
import "./SafeMath.sol";

contract Token is IERC20, IMintableToken, IDividends {
  using SafeMath for uint256;

  // ------------------------------------------ //
  // ----- BEGIN: DO NOT EDIT THIS SECTION ---- //
  // ------------------------------------------ //
  uint256 public totalSupply;
  uint256 public decimals = 18;
  string public name = "Test token";
  string public symbol = "TEST";
  mapping(address => uint256) public balanceOf;
  // ------------------------------------------ //
  // ----- END: DO NOT EDIT THIS SECTION ------ //
  // ------------------------------------------ //

  // ERC20 allowance
  mapping(address => mapping(address => uint256)) private allowances;

  // Holder tracking
  address[] private holders;
  mapping(address => uint256) private holderIndex; // index + 1

  // Dividend tracking
  mapping(address => uint256) private dividends;

  // ---------------- ERC20 ----------------

  function allowance(address owner, address spender)
    external
    view
    override
    returns (uint256)
  {
    return allowances[owner][spender];
  }

  function approve(address spender, uint256 value)
    external
    override
    returns (bool)
  {
    allowances[msg.sender][spender] = value;
    return true;
  }

  function transfer(address to, uint256 value)
    external
    override
    returns (bool)
  {
    _transfer(msg.sender, to, value);
    return true;
  }

  function transferFrom(address from, address to, uint256 value)
    external
    override
    returns (bool)
  {
    uint256 allowed = allowances[from][msg.sender];
    require(allowed >= value, "allowance too low");

    allowances[from][msg.sender] = allowed.sub(value);
    _transfer(from, to, value);
    return true;
  }

  function _transfer(address from, address to, uint256 value) internal {
    require(balanceOf[from] >= value, "insufficient balance");

    if (value == 0) return;

    balanceOf[from] = balanceOf[from].sub(value);
    balanceOf[to] = balanceOf[to].add(value);

    _updateHolder(from);
    _updateHolder(to);
  }

  // ---------------- Mint / Burn ----------------

  function mint() external payable override {
    require(msg.value > 0, "no value");

    balanceOf[msg.sender] = balanceOf[msg.sender].add(msg.value);
    totalSupply = totalSupply.add(msg.value);

    _addHolder(msg.sender);
  }

  function burn(address payable dest) external override {
    uint256 amount = balanceOf[msg.sender];
    require(amount > 0, "nothing to burn");

    balanceOf[msg.sender] = 0;
    totalSupply = totalSupply.sub(amount);

    _removeHolder(msg.sender);

    dest.transfer(amount);
  }

  // ---------------- Holders ----------------

  function getNumTokenHolders()
    external
    view
    override
    returns (uint256)
  {
    return holders.length;
  }

  function getTokenHolder(uint256 index)
    external
    view
    override
    returns (address)
  {
    require(index > 0 && index <= holders.length, "index out of bounds");
    return holders[index - 1];
  }

  function _addHolder(address user) internal {
    if (holderIndex[user] == 0 && balanceOf[user] > 0) {
      holders.push(user);
      holderIndex[user] = holders.length;
    }
  }

  function _removeHolder(address user) internal {
    uint256 idx = holderIndex[user];
    if (idx == 0) return;

    uint256 lastIdx = holders.length;
    if (idx != lastIdx) {
      address last = holders[lastIdx - 1];
      holders[idx - 1] = last;
      holderIndex[last] = idx;
    }

    holders.pop();
    holderIndex[user] = 0;
  }

  function _updateHolder(address user) internal {
    if (balanceOf[user] == 0) {
      _removeHolder(user);
    } else {
      _addHolder(user);
    }
  }

  // ---------------- Dividends ----------------

  function recordDividend() external payable override {
    require(msg.value > 0, "no dividend");
    require(totalSupply > 0, "no holders");

    for (uint256 i = 0; i < holders.length; i++) {
      address h = holders[i];
      uint256 share = msg.value.mul(balanceOf[h]).div(totalSupply);
      dividends[h] = dividends[h].add(share);
    }
  }

  function getWithdrawableDividend(address payee)
    external
    view
    override
    returns (uint256)
  {
    return dividends[payee];
  }

  function withdrawDividend(address payable dest)
    external
    override
  {
    uint256 amount = dividends[msg.sender];
    require(amount > 0, "no dividend");

    dividends[msg.sender] = 0;
    dest.transfer(amount);
  }
}