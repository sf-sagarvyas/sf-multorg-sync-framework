/**
 * SyncEventConsumer
 * Receives Platform Events on the TARGET org and applies record changes.
 * Handles INSERT, UPDATE, DELETE with conflict detection.
 * Author: Sagar Vyas | sf-sagarvyas
 */
public with sharing class SyncEventConsumer {

    public static void processEvents(List<RecordSyncEvent__e> events) {
        List<SyncLog__c> logs = new List<SyncLog__c>();

        for (RecordSyncEvent__e evt : events) {
            SyncLog__c log = new SyncLog__c();
            log.CorrelationId__c  = evt.CorrelationId__c;
            log.SourceOrgId__c    = evt.SourceOrgId__c;
            log.ObjectApiName__c  = evt.ObjectApiName__c;
            log.RecordId__c       = evt.RecordId__c;
            log.OperationType__c  = evt.OperationType__c;
            log.ReceivedAt__c     = System.now();

            try {
                applyRecord(evt);
                log.Status__c  = 'Success';
            } catch (ConflictException ce) {
                log.Status__c      = 'Conflict';
                log.ErrorDetail__c = ce.getMessage();
                handleConflict(evt, ce);
            } catch (Exception ex) {
                log.Status__c      = 'Failed';
                log.ErrorDetail__c = ex.getMessage();
                if (evt.RetryCount__c < 3) {
                    scheduleRetry(evt);
                }
            }
            logs.add(log);
        }

        if (!logs.isEmpty()) insert logs;
    }

    private static void applyRecord(RecordSyncEvent__e evt) {
        Schema.SObjectType sobjType = Schema.getGlobalDescribe().get(evt.ObjectApiName__c);
        if (sobjType == null) throw new SyncException('Unknown object: ' + evt.ObjectApiName__c);

        if (evt.OperationType__c == 'DELETE') {
            SObject rec = sobjType.newSObject(evt.RecordId__c);
            delete rec;
            return;
        }

        Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(evt.PayloadJSON__c);

        // Conflict detection: check if record was locally modified after source event
        if (evt.OperationType__c == 'UPDATE') {
            List<SObject> existing = Database.query(
                'SELECT Id, LastModifiedDate FROM ' + evt.ObjectApiName__c +
                ' WHERE Id = \'' + evt.RecordId__c + '\' LIMIT 1'
            );
            if (!existing.isEmpty()) {
                DateTime localModified = (DateTime) existing[0].get('LastModifiedDate');
                // If local record was modified more recently than the event publish time,
                // raise conflict for resolution
                if (localModified > evt.CreatedDate) {
                    throw new ConflictException('Local record modified after sync event. RecordId: ' + evt.RecordId__c);
                }
            }
        }

        SObject rec = sobjType.newSObject();
        for (String field : payload.keySet()) {
            try {
                rec.put(field, payload.get(field));
            } catch (Exception e) { /* skip non-writable fields */ }
        }

        upsert rec Id;
    }

    private static void handleConflict(RecordSyncEvent__e evt, ConflictException ce) {
        // Create a conflict record for manual review
        SyncLog__c conflict = new SyncLog__c(
            CorrelationId__c  = evt.CorrelationId__c + '-CONFLICT',
            ObjectApiName__c  = evt.ObjectApiName__c,
            RecordId__c       = evt.RecordId__c,
            Status__c         = 'Conflict-Pending',
            ErrorDetail__c    = ce.getMessage(),
            PayloadJSON__c    = evt.PayloadJSON__c,
            ReceivedAt__c     = System.now()
        );
        insert conflict;
    }

    private static void scheduleRetry(RecordSyncEvent__e evt) {
        System.enqueueJob(new SyncRetryQueueable(evt));
    }

    public class ConflictException extends Exception {}
    public class SyncException extends Exception {}
}
