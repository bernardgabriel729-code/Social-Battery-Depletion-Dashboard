## Overview

This PR adds the core smart contracts for the Social Battery Depletion Dashboard system. The implementation provides blockchain-based tracking for social energy expenditure during prolonged social interactions.

## Changes

### New Contracts

#### 1. Exit Strategy Rehearsal Timer (`exit-strategy-rehearsal-timer.clar`)
**Purpose**: Tracks watch glance frequency during social interactions as a proxy for social battery depletion.

**Features**:
- User profile initialization with customizable thresholds
- Session-based tracking with start/end functionality
- Real-time glance recording with timestamps
- Automatic calculation of glances per minute
- Historical data storage and retrieval
- Threshold alert system
- Global statistics aggregation

**Key Functions**:
- `initialize-user`: Set up user profile with personal threshold
- `start-session`: Begin new tracking session
- `record-glance`: Log a watch glance event
- `end-session`: Finalize session and calculate statistics
- `update-threshold`: Modify personal alert threshold
- `get-user-stats`: Retrieve user's overall statistics
- `get-session`: Query specific session details
- `check-threshold-alert`: Check if current session exceeds threshold
- `get-average-glances-per-minute`: Calculate user's average rate

**Data Structures**:
- User glance data (total glances, sessions, thresholds)
- Session tracking (glance counts, timestamps, rates)
- Event logging (individual glance timestamps)

**Contract Size**: 289 lines

#### 2. Small Talk Entropy Maximizer (`small-talk-entropy-maximizer.clar`)
**Purpose**: Monitors conversational patterns to identify repetitive discussion loops, particularly around weather and traffic topics.

**Features**:
- Conversation session tracking
- Topic occurrence monitoring with hash-based identification
- Entropy calculation for conversation diversity
- Repetition detection and counting
- Small talk dominance analysis (weather/traffic topics)
- User diversity scoring
- Global conversation statistics

**Key Functions**:
- `initialize-user`: Set up user conversation tracking
- `start-conversation`: Begin new conversation session
- `log-topic`: Record mention of a discussion topic
- `end-conversation`: Finalize conversation and calculate entropy
- `get-user-stats`: Retrieve user conversation statistics
- `get-conversation`: Query specific conversation details
- `get-diversity-score`: Calculate topic diversity percentage
- `is-boring-conversation`: Check if entropy is below threshold
- `get-repetition-rate`: Calculate percentage of repeated topics
- `check-small-talk-dominance`: Analyze weather/traffic topic prevalence

**Data Structures**:
- User conversation metadata (totals, entropy averages, repetitions)
- Conversation tracking (topic counts, entropy scores, duration)
- Topic occurrence registry (counts, timestamps, hashes)
- Global topic statistics

**Contract Size**: 377 lines

## Technical Details

### Implementation Highlights

**Error Handling**:
- Comprehensive error codes for all failure scenarios
- Input validation on all public functions
- Proper unwrapping with meaningful error messages

**Data Integrity**:
- Use of `stacks-block-height` for reliable timestamping
- Atomic updates to prevent data inconsistencies
- Proper use of `map-set` and `merge` operations

**Optimization**:
- Efficient data structures for quick lookups
- Minimal on-chain computation
- Strategic use of read-only functions

**Security**:
- No cross-contract dependencies (reduced attack surface)
- User-scoped data access
- Input validation on all parameters

### Testing

Both contracts pass `clarinet check` validation with only minor warnings about untrusted input (which is expected for user-provided parameters).

**Validation Results**:
```
✔ 2 contracts checked
! 2 warnings detected (expected, related to user input validation)
```

## Configuration Updates

- `Clarinet.toml`: Added both contract definitions
- `package.json`: No changes required (uses existing test framework)

## Quality Metrics

- **Total Lines of Contract Code**: 666 lines
- **Exit Strategy Timer**: 289 lines
- **Small Talk Maximizer**: 377 lines
- **Public Functions**: 15 total (7 + 8)
- **Read-Only Functions**: 16 total (8 + 8)
- **Error Codes**: 11 unique error types
- **Data Maps**: 7 total data structures

## Usage Examples

### Exit Strategy Timer

```clarity
;; Initialize user with threshold of 10 glances/minute
(contract-call? .exit-strategy-rehearsal-timer initialize-user u10)

;; Start tracking a social interaction
(contract-call? .exit-strategy-rehearsal-timer start-session)

;; Record glances throughout the interaction
(contract-call? .exit-strategy-rehearsal-timer record-glance)
(contract-call? .exit-strategy-rehearsal-timer record-glance)
(contract-call? .exit-strategy-rehearsal-timer record-glance)

;; End session and get statistics
(contract-call? .exit-strategy-rehearsal-timer end-session)
```

### Small Talk Entropy Maximizer

```clarity
;; Initialize user profile
(contract-call? .small-talk-entropy-maximizer initialize-user)

;; Start tracking a conversation
(contract-call? .small-talk-entropy-maximizer start-conversation)

;; Log topics as they're discussed (1=weather, 2=traffic)
(contract-call? .small-talk-entropy-maximizer log-topic u1 0x1234...)
(contract-call? .small-talk-entropy-maximizer log-topic u2 0x5678...)
(contract-call? .small-talk-entropy-maximizer log-topic u1 0x1234...)

;; End conversation and get entropy analysis
(contract-call? .small-talk-entropy-maximizer end-conversation)

;; Check if conversation was boring
(contract-call? .small-talk-entropy-maximizer is-boring-conversation tx-sender)
```

## Integration Notes

These contracts are designed to work independently without cross-contract calls, ensuring:
- Simplified deployment
- Reduced gas costs
- Minimized attack surface
- Easy testing and verification

## Future Enhancements

Potential additions for future iterations:
- Integration with notification systems for threshold alerts
- Analytics dashboard for pattern visualization
- Social battery prediction models based on historical data
- Group interaction tracking
- Export functionality for personal analytics

## Testing Recommendations

1. **Unit Testing**: Test each function with various inputs
2. **Session Testing**: Verify multi-session workflows
3. **Edge Cases**: Test threshold boundaries, zero values
4. **Gas Optimization**: Profile function call costs
5. **Integration**: Test both contracts in parallel usage scenarios

## Deployment Checklist

- [x] Contracts implement all required functionality
- [x] Code passes `clarinet check` validation
- [x] Error handling is comprehensive
- [x] Data structures are optimized
- [x] Functions are properly documented
- [x] No cross-contract dependencies
- [x] Proper use of Clarity idioms
- [x] Configuration files updated

## Notes

This implementation focuses on simplicity and correctness while maintaining extensibility for future features. The contracts use straightforward Clarity patterns and avoid unnecessary complexity, making them easy to audit and maintain.
