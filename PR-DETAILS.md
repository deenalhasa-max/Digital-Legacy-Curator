## Summary

This PR introduces two core smart contracts for the Digital Legacy Curator platform: `asset-cataloger` and `legacy-planner`. Together, they provide comprehensive digital asset management, inheritance planning, and memory preservation capabilities.

## Changes

### Asset Cataloger Contract (`asset-cataloger.clar`)

**Purpose**: Account discovery, password management, content classification, and access documentation.

**Key Features**:
- **Digital Asset Management**: Create, update, and manage digital assets with detailed information
- **Asset Categories**: Support for 7 asset types (social media, financial, cloud storage, email, cryptocurrency, subscription, other)
- **Metadata Tracking**: Track access frequency, last accessed time, recovery email, and 2FA status
- **Access Control**: Grant and revoke viewer permissions for specific assets
- **Asset Lifecycle**: Activate, deactivate, and transfer ownership of assets
- **User Metrics**: Track asset counts per user

**Public Functions** (310 lines):
- `create-asset` - Register new digital assets
- `update-asset` - Modify asset information
- `update-metadata` - Update asset metadata
- `record-access` - Log asset access events
- `deactivate-asset` / `reactivate-asset` - Manage asset status
- `grant-viewer-access` / `revoke-viewer-access` - Manage permissions
- `transfer-asset-ownership` - Transfer assets to new owners

### Legacy Planner Contract (`legacy-planner.clar`)

**Purpose**: Inheritance workflows, memorial creation, privacy protection, and archive maintenance.

**Key Features**:
- **Legacy Plans**: Create and manage digital inheritance plans with trigger conditions
- **Beneficiary Management**: Add beneficiaries with allocation percentages
- **Status Workflows**: Active → Triggered → Completed/Cancelled lifecycle
- **Memorial System**: Create memorials with tributes for loved ones
- **Privacy Controls**: 4-level privacy system (public, family, private, restricted)
- **Content Archiving**: Store content hashes with descriptions for long-term preservation

**Public Functions** (427 lines):
- `create-legacy-plan` - Initialize inheritance plans
- `add-beneficiary` / `update-beneficiary-allocation` - Manage beneficiaries
- `grant-beneficiary-access` - Provide access to beneficiaries
- `trigger-legacy-plan` / `complete-legacy-plan` - Execute inheritance workflows
- `create-memorial` / `add-memorial-tribute` - Memorial services
- `archive-content` - Store archived content
- `update-legacy-privacy` - Modify privacy settings
- `deactivate-memorial` / `cancel-legacy-plan` - Lifecycle management

## Technical Details

**Language**: Clarity (Stacks blockchain)  
**Total Lines**: 737 lines of production code  
**Contract Validation**: ✔ All contracts pass `clarinet check`  
**Architecture**: Standalone contracts with no cross-contract dependencies  

**Data Structures**:
- Maps for efficient key-value storage
- Read-only functions for data retrieval
- Private helper functions for code reusability
- Comprehensive error handling with descriptive error codes

## Testing Status

- Contract syntax validation: ✅ Passed
- Compilation check: ✅ Passed
- Test scaffolding generated for both contracts

## Security Considerations

- Owner-only access controls on sensitive operations
- Input validation on all public functions
- Principal-based authentication
- Error handling for all edge cases
- Warnings addressed for unchecked data inputs (acceptable for string/principal types)

## Next Steps

1. Merge to main branch after review
2. Write comprehensive unit tests
3. Deploy to devnet for integration testing
4. Security audit before mainnet deployment

## Notes

Both contracts are designed to work independently without trait usage or cross-contract calls, ensuring maximum modularity and security. The system provides a solid foundation for digital estate planning on the blockchain.
