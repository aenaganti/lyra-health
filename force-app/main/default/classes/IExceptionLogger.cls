/**
 * Publishes exception telemetry as Exception_Event__e platform events for downstream logging.
 */
public interface IExceptionLogger {
    void logException(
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
    );

    void logException(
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
    );

    void logException(
        String recordId,
        Exception ex,
        String alertType,
        String className,
        String methodName,
        Id userId
    );

    void logException(List<Exception_Event__e> exceptionEvents);

    void logException(
        Database.SaveResult saveResult,
        String alertType,
        String className,
        String methodName,
        Id userId
    );

    void logException(
        List<Database.SaveResult> saveResults,
        String alertType,
        String className,
        String methodName,
        Id userId
    );

    void logException(
        List<Database.SaveResult> saveResults,
        String alertType,
        String className,
        String methodName,
        Id userId,
        String payload
    );

    void logException(
        Database.UpsertResult upsertResult,
        String alertType,
        String className,
        String methodName,
        Id userId
    );

    void logException(
        List<Database.UpsertResult> upsertResults,
        String alertType,
        String className,
        String methodName,
        Id userId
    );

    void logException(
        Database.DeleteResult deleteResult,
        String alertType,
        String className,
        String methodName,
        Id userId
    );

    void logException(
        List<Database.DeleteResult> deleteResults,
        String alertType,
        String className,
        String methodName,
        Id userId
    );

    Exception_Event__e buildExceptionEvent(
        String recordId,
        List<Database.Error> errors,
        String alertType,
        String className,
        String methodName,
        Id userId
    );

    Exception_Event__e buildExceptionEvent(
        String recordId,
        List<Database.Error> errors,
        String alertType,
        String className,
        String methodName,
        Id userId,
        String payload
    );

    Exception_Event__e buildExceptionEvent(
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
    );
}