/**
 * HttpCalloutMock for unit tests. Construct with a risk tier and status code
 * to simulate different API responses without making real HTTP calls.
 */
@IsTest
public class CredentialingApiMock implements HttpCalloutMock {
    private final String riskTier;
    private final Integer statusCode;
    private static Integer callCount = 0;

    public CredentialingApiMock() {
        this('Low', 200);
    }

    public CredentialingApiMock(String riskTier) {
        this(riskTier, 200);
    }

    public CredentialingApiMock(String riskTier, Integer statusCode) {
        this.riskTier = riskTier;
        this.statusCode = statusCode;
    }

    public HTTPResponse respond(HTTPRequest req) {
        callCount++;
        HttpResponse res = new HttpResponse();
        res.setStatusCode(statusCode);
        if (statusCode == 200) {
            res.setHeader('Content-Type', 'application/json');
            res.setBody(
                '{"verified":true,"risk_tier":"' +
                    riskTier +
                    '","verification_id":"VER-' +
                    callCount +
                    '","license_active":true}'
            );
        } else {
            res.setBody('{"error":"Service unavailable"}');
        }
        return res;
    }

    public static Integer getCallCount() {
        return callCount;
    }

    public static void resetCallCount() {
        callCount = 0;
    }
}