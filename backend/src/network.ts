import { setDefaultAutoSelectFamilyAttemptTimeout } from 'node:net';

/**
 * Node tries each address of a host for only 250 ms before moving on
 * ("Happy Eyeballs"). On networks without IPv6, talking to a far-away edge (the
 * ngrok tunnel's nearest edge is São Paulo), every IPv4 attempt can take longer
 * than that, so all of them get cut off and the database looks unreachable.
 * Giving each attempt more time keeps the fallback and fixes the timeouts.
 * Import this before anything opens a connection.
 */
setDefaultAutoSelectFamilyAttemptTimeout(2500);
