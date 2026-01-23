# MerkleDrop

Simple example demonstrating the benefits of using Merkle Tree Commitments in an airdrop contract.

## Results 

For `10,000` token allocations: 

### No optimization:

``` shell
forge t --mt testFuzz_Claim --gas-report 
```

| Approach                  | Contract           | Deployment size (bytes) | Deployment Cost (gas) | Avg Claim Cost (gas) |
|---------------------------|--------------------|-------------------------|-----------------------|----------------------|
| Naive                     | `ExpensiveAirdrop` | 642,529                 | 240,224,168           | 30,856               |
| Merkle Root + `uint256[]` | `MerkleAirdropArr` | 3,839`(x167▼)`          | 773,185`(x310▼)`      | 58,331`(x1.89🔺)`    |
| Merkle Root + `mapping`   | `MerkleAirdropMap` | 2,782`(x230▼)`          | 636,433`(x377▼)`      | 57,387`(x1.86🔺)`    |

### With `--optimizer-runs 200`:

``` shell
forge test --optimize --optimizer-runs 200 --mt testFuzz_Claim --gas-report
```

| Approach                  | Contract           | Deployment size (bytes) | Deployment Cost (gas) | Avg Claim Cost (gas) |
|---------------------------|--------------------|-------------------------|-----------------------|----------------------|
| Naive                     | `ExpensiveAirdrop` | 641,306                 | 235,728,893           | 29,494               |
| Merkle Root + `uint256[]` | `MerkleAirdropArr` | 1,915`(x335▼)`          | 498,572`(x472▼)`      | 54,737`(x1.86🔺)`    |
| Merkle Root + `mapping`   | `MerkleAirdropMap` | 1,403`(x457▼)`          | 355,253`(x663▼)`      | 53,522`(x1.81🔺)`    |

## Conclusions

1. Leveraging Merkle Tree Commitments **shifts** the airdrop **costs from the contract owner to token holders.** 
2. Storing completed claims bitmap in `mapping(uint256 => uint256)` is better than in `uint256[]`.
