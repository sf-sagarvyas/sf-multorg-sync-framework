/**
 * SyncLogger - Utility for logging publish results
 * Author: Sagar Vyas | sf-sagarvyas
 */
public with sharing class SyncLogger {
    public static void logPublishResults(List<Database.SaveResult> results, List<RecordSyncEvent__e> events) {
        List<SyncLog__c> logs = new List<SyncLog__c>();
        for (Integer i = 0; i < results.size(); i++) {
            Database.SaveResult sr = results[i];
            if (!sr.isSuccess()) {
                SyncLog__c log = new SyncLog__c(
                    CorrelationId__c = events[i].CorrelationId__c,
                    ObjectApiName__c = events[i].ObjectApiName__c,
                    RecordId__c      = events[i].RecordId__c,
                    Status__c        = 'PublishFailed',
                    ErrorDetail__c   = sr.getErrors()[0].getMessage(),
                    ReceivedAt__c    = System.now()
                );
                logs.add(log);
            }
        }
        if (!logs.isEmpty()) insert logs;
    }
}
