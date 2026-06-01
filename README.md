# SF Multi-Org Data Sync Framework

A production-grade framework for **real-time, bi-directional record synchronisation across Salesforce orgs** using Platform Events, with built-in conflict detection, retry logic, and audit logging.

## Problem Solved
Standard Salesforce has no native cross-org sync capability. Organisations running parent/child org models (or acquired company integrations) resort to fragile middleware. This framework brings sync natively into Salesforce using Platform Events.

## Architecture

```
SOURCE ORG                          TARGET ORG
──────────────────────────────────────────────────────
[Apex Trigger / Automation]
        │
        ▼
[SyncEventPublisher]  ──── RecordSyncEvent__e ────►  [RecordSyncEventTrigger]
        │               (Platform Event Channel)              │
[SyncConfig__mdt]                                    [SyncEventConsumer]
(routing rules)                                               │
                                                    ┌─────────┴──────────┐
                                                    │  Conflict Detection │
                                                    │  Upsert / Delete    │
                                                    │  SyncRetryQueueable │
                                                    └─────────┬──────────┘
                                                              │
                                                        [SyncLog__c]
```

## Components
| Component | Type | Purpose |
|-----------|------|---------|
| `SyncEventPublisher` | Apex Class | Publishes sync events from source org |
| `SyncEventConsumer` | Apex Class | Processes events on target org |
| `SyncRetryQueueable` | Queueable Apex | Exponential backoff retry (max 3 attempts) |
| `SyncLogger` | Apex Utility | Logs publish failures |
| `RecordSyncEvent__e` | Platform Event | Cross-org message carrier |
| `SyncConfig__mdt` | Custom Metadata | Routing config (no hardcoding) |
| `SyncLog__c` | Custom Object | Full audit trail of sync operations |

## Key Features
- ✅ **Zero middleware** — pure Salesforce Platform Events
- ✅ **Conflict detection** — last-write-wins with local modification check
- ✅ **Configurable routing** via Custom Metadata (no code changes for new objects)
- ✅ **Retry on failure** — up to 3 retries with Queueable Apex
- ✅ **Full audit log** in `SyncLog__c`
- ✅ **Supports** INSERT, UPDATE, DELETE operations

## Deployment

```bash
# Deploy to Source Org
sf org login web --alias sourceOrg
sf project deploy start --source-dir force-app --target-org sourceOrg

# Deploy to Target Org  
sf org login web --alias targetOrg
sf project deploy start --source-dir force-app --target-org targetOrg

# Configure SyncConfig__mdt records in both orgs
```

## Author
**Sagar Vyas** | Salesforce Architect | [github.com/sf-sagarvyas](https://github.com/sf-sagarvyas)
