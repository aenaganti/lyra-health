trigger ExceptionEventsTrigger on Exception_Event__e (after insert) {
    fflib_SObjectDomain.triggerHandler(ExceptionEvents.class);
}