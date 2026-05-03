trigger VerificationEventTrigger on Verification_Event__e(after insert) {
    fflib_SObjectDomain.triggerHandler(VerificationEventHandler.class);
}