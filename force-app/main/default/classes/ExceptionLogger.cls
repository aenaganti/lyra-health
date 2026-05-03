/**
 * Default IExceptionLogger: builds Exception_Event__e records and publishes via EventBus.
 */
public with sharing class ExceptionLogger implements IExceptionLogger {
    private static final Integer LONG_TEXT_MAX = 32768;
    private static final Integer TEXT_255_MAX = 255;
    private static final Integer TEXT_100_MAX = 100;
    private static final Integer TEXT_18_MAX = 18;
    private static final String DML_ERROR_TYPE = 'Database.Error';

    public ExceptionLogger() {
    }

    public void logException(
        String recordId,
        String nestedException,
        Integer lineNumber,
        String errorMessage,
        String stackTrace,
        String exceptionType,
        String alertType,
        String className,
        String methodName,
        Id userId,
        String payload
    ) {
        logException(
            new List<Exception_Event__e>{
                buildExceptionEvent(
                    recordId,
                    nestedException,
                    lineNumber,
                    errorMessage,
                    stackTrace,
                    exceptionType,
                    alertType,
                    className,
                    methodName,
                    userId,
                    payload
                )
            }
        );
    }

    public void logException(
        String recordId,
        String nestedException,
        Integer lineNumber,
        String errorMessage,
        String stackTrace,
        String exceptionType,
        String alertType,
        String className,
        String methodName,
        Id userId
    ) {
        logException(
            recordId,
            nestedException,
            lineNumber,
            errorMessage,
            stackTrace,
            exceptionType,
            alertType,
            className,
            methodName,
            userId,
            null
        );
    }

    public void logException(
        String recordId,
        Exception ex,
        String alertType,
        String className,
        String methodName,
        Id userId
    ) {
        String causeText = ex.getCause() != null ? String.valueOf(ex.getCause()) : null;
        logException(
            recordId,
            causeText,
            ex.getLineNumber(),
            ex.getMessage(),
            ex.getStackTraceString(),
            ex.getTypeName(),
            alertType,
            className,
            methodName,
            userId,
            null
        );
    }

    public void logException(List<Exception_Event__e> exceptionEvents) {
        if (exceptionEvents == null || exceptionEvents.isEmpty()) {
            return;
        }
        EventBus.publish(exceptionEvents);
    }

    public void logException(
        Database.SaveResult saveResult,
        String alertType,
        String className,
        String methodName,
        Id userId
    ) {
        logException(new List<Database.SaveResult>{ saveResult }, alertType, className, methodName, userId);
    }

    public void logException(
        List<Database.SaveResult> saveResults,
        String alertType,
        String className,
        String methodName,
        Id userId
    ) {
        logException(saveResults, alertType, className, methodName, userId, null);
    }

    public void logException(
        List<Database.SaveResult> saveResults,
        String alertType,
        String className,
        String methodName,
        Id userId,
        String payload
    ) {
        List<Exception_Event__e> events = new List<Exception_Event__e>();
        if (saveResults == null) {
            return;
        }
        for (Database.SaveResult sr : saveResults) {
            if (!sr.isSuccess()) {
                events.add(
                    buildExceptionEvent(
                        recordIdToString(sr.getId()),
                        sr.getErrors(),
                        alertType,
                        className,
                        methodName,
                        userId,
                        payload
                    )
                );
            }
        }
        logException(events);
    }

    public void logException(
        Database.UpsertResult upsertResult,
        String alertType,
        String className,
        String methodName,
        Id userId
    ) {
        logException(new List<Database.UpsertResult>{ upsertResult }, alertType, className, methodName, userId);
    }

    public void logException(
        List<Database.UpsertResult> upsertResults,
        String alertType,
        String className,
        String methodName,
        Id userId
    ) {
        List<Exception_Event__e> events = new List<Exception_Event__e>();
        if (upsertResults == null) {
            return;
        }
        for (Database.UpsertResult ur : upsertResults) {
            if (!ur.isSuccess()) {
                events.add(
                    buildExceptionEvent(
                        recordIdToString(ur.getId()),
                        ur.getErrors(),
                        alertType,
                        className,
                        methodName,
                        userId,
                        null
                    )
                );
            }
        }
        logException(events);
    }

    public void logException(
        Database.DeleteResult deleteResult,
        String alertType,
        String className,
        String methodName,
        Id userId
    ) {
        logException(new List<Database.DeleteResult>{ deleteResult }, alertType, className, methodName, userId);
    }

    public void logException(
        List<Database.DeleteResult> deleteResults,
        String alertType,
        String className,
        String methodName,
        Id userId
    ) {
        List<Exception_Event__e> events = new List<Exception_Event__e>();
        if (deleteResults == null) {
            return;
        }
        for (Database.DeleteResult dr : deleteResults) {
            if (!dr.isSuccess()) {
                events.add(
                    buildExceptionEvent(
                        recordIdToString(dr.getId()),
                        dr.getErrors(),
                        alertType,
                        className,
                        methodName,
                        userId,
                        null
                    )
                );
            }
        }
        logException(events);
    }

    public Exception_Event__e buildExceptionEvent(
        String recordId,
        List<Database.Error> errors,
        String alertType,
        String className,
        String methodName,
        Id userId
    ) {
        return buildExceptionEvent(recordId, errors, alertType, className, methodName, userId, null);
    }

    public Exception_Event__e buildExceptionEvent(
        String recordId,
        List<Database.Error> errors,
        String alertType,
        String className,
        String methodName,
        Id userId,
        String payload
    ) {
        String fieldNames = '';
        String errorMessage = '';
        if (errors != null) {
            for (Database.Error err : errors) {
                if (err.getFields() != null && !err.getFields().isEmpty()) {
                    fieldNames += String.join(err.getFields(), ';') + ';';
                }
                errorMessage += String.valueOf(err.getStatusCode()) + '-' + err.getMessage() + ';';
            }
        }
        String payloadOut = '';
        if (!String.isBlank(fieldNames)) {
            payloadOut = 'Fields:' + fieldNames;
        }
        if (!String.isBlank(payload)) {
            payloadOut += String.isBlank(payloadOut) ? '' : '\n';
            payloadOut += payload;
        }
        return buildExceptionEvent(
            recordId,
            null,
            null,
            truncate(errorMessage, LONG_TEXT_MAX),
            null,
            DML_ERROR_TYPE,
            alertType,
            className,
            methodName,
            userId,
            String.isBlank(payloadOut) ? null : truncate(payloadOut, LONG_TEXT_MAX)
        );
    }

    public Exception_Event__e buildExceptionEvent(
        String recordId,
        String nestedException,
        Integer lineNumber,
        String errorMessage,
        String stackTrace,
        String exceptionType,
        String alertType,
        String className,
        String methodName,
        Id userId,
        String payload
    ) {
        Exception_Event__e evt = new Exception_Event__e();
        evt.Record_Id__c = truncate(recordId, TEXT_18_MAX);
        evt.Nested_Exception__c = truncate(nestedException, LONG_TEXT_MAX);
        evt.Line_Number__c = lineNumber;
        evt.Error_Message__c = truncate(errorMessage, LONG_TEXT_MAX);
        evt.Stack_Trace__c = truncate(stackTrace, LONG_TEXT_MAX);
        evt.Type__c = truncate(exceptionType, TEXT_255_MAX);
        evt.Alert_Type__c = truncate(alertType, TEXT_100_MAX);
        evt.Class_Name__c = truncate(className, TEXT_255_MAX);
        evt.Method_Name__c = truncate(methodName, TEXT_255_MAX);
        evt.User_Id__c = userId == null ? null : truncate(String.valueOf(userId), TEXT_18_MAX);
        evt.Payload__c = truncate(payload, LONG_TEXT_MAX);
        return evt;
    }

    private static String recordIdToString(Id recordId) {
        return recordId == null ? null : String.valueOf(recordId);
    }

    private static String truncate(String value, Integer maxLen) {
        if (value == null || maxLen == null || maxLen <= 0) {
            return value;
        }
        if (value.length() <= maxLen) {
            return value;
        }
        return value.substring(0, maxLen);
    }
}