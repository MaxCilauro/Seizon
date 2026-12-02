import { randomBytes, randomInt } from "node:crypto";

const SECRET_TOKEN_BYTES = 16;
const CALL_IDENTIFIER_LENGTH = 10;
const CALL_IDENTIFIER_ALPHABET = "abcdefghijklmnopqrstuvwxyz0123456789";

export const createSecretToken = (): string =>
    randomBytes(SECRET_TOKEN_BYTES).toString("base64url");

const randomCallIdentifierCharacter = (): string =>
    CALL_IDENTIFIER_ALPHABET[randomInt(CALL_IDENTIFIER_ALPHABET.length)];

export const createCallIdentifier = (): string =>
    Array.from(
        { length: CALL_IDENTIFIER_LENGTH },
        randomCallIdentifierCharacter,
    ).join("");
