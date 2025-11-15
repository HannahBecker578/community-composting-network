## Description

This PR adds the `composting-cycle-manager` smart contract to enable community-driven organic waste management through a complete composting lifecycle system.

## Key Features

### Participant Management
- Register community members as participants
- Track individual waste contributions and compost received
- Manage participant activation status

### Waste Collection Coordination
- Schedule waste collection from registered participants
- Record actual waste amounts collected
- Link collections to specific composting batches

### Batch Lifecycle Management
- Create composting batches to track waste through processing stages
- Monitor batch progression: collecting → processing → ready → distributed
- Track temperature, moisture levels, and quality metrics
- Manage multiple batches simultaneously

### Compost Distribution
- Allocate finished compost to participants and community gardens
- Track distribution history and purposes
- Prevent over-allocation with inventory validation
- Automatically update batch status when fully distributed

### Data Tracking
- Aggregate statistics on total waste collected and compost produced
- Individual participant contribution and receipt records
- Complete audit trail for environmental impact reporting

## Technical Implementation

The contract uses:
- **Data Maps** for storing participants, batches, schedules, and distributions
- **Status Constants** to enforce proper batch lifecycle transitions
- **Authorization Controls** to restrict administrative functions
- **Input Validation** to ensure data integrity
- **Aggregate Tracking** for system-wide metrics

## Contract Functions

**Read-Only Functions:**
- `get-participant`, `get-participant-by-id`
- `get-batch`, `get-collection-schedule`, `get-distribution`
- `get-total-waste-collected`, `get-total-compost-produced`
- `get-batch-distributed-amount`

**Public Functions:**
- `register-participant` - Register new community members
- `update-participant-status` - Manage participant activation
- `create-batch` - Initiate new composting batches
- `schedule-collection` - Plan waste pickup schedules
- `record-collection` - Log actual waste collected
- `start-processing` - Begin composting process
- `update-batch-monitoring` - Record environmental metrics
- `mark-batch-ready` - Finalize compost production
- `distribute-compost` - Allocate finished compost

## Testing

Contract has been validated with `clarinet check` and passes all syntax checks.

## Environmental Impact

This system enables communities to:
- Divert organic waste from landfills
- Create nutrient-rich compost for local agriculture
- Track and measure sustainability efforts
- Build community engagement around environmental stewardship
