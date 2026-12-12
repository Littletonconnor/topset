import { test } from "vitest";
import { caughtErrors } from "./caughtErrors.ts";
import { ruleTester } from "./ruleTester.ts";

const FILE = "apps/api/src/services/notes.ts";
const MESSAGE =
  'A caught error is rethrown, or logged with logger.log("error", "<what failed>", { err }) so it reaches crash reporting. ' +
  "A failure that is part of normal use (input that does not parse) is caught without naming the error: `catch { ... }`.";

test("caught-errors accepts the valid cases and reports the invalid ones", () => {
  ruleTester.run("caught-errors", caughtErrors, {
    valid: [
      { code: "try { a(); } catch { b(); }", filename: FILE },
      {
        code: "try { a(); } catch (error) { if (!(error instanceof Rollback)) { throw error; } return error.value; }",
        filename: FILE,
      },
      {
        code: 'try { a(); } catch (error) { if (x) { throw error; } else { logger.log("error", "a failed", { err: error }); } }',
        filename: FILE,
      },
      {
        code: 'try { a(); } catch (error) { context.logger.log("error", "tool failed", { err: error }); throw error; }',
        filename: FILE,
      },
      { code: 'try { a(); } catch (err) { logger.log("error", "save failed", { err }); }', filename: FILE },
      { code: "p.catch(() => null);", filename: FILE },
      { code: "p.catch((error) => { throw new Wrapped(error); });", filename: FILE },
      { code: "try { a(); } catch (error) { b(); }", filename: "apps/api/test/serve.ts" },
    ],
    invalid: [
      { code: "try { a(); } catch (error) { return null; }", filename: FILE, errors: [{ message: MESSAGE }] },
      { code: "p.catch((error) => fallback);", filename: FILE, errors: [{ message: MESSAGE }] },
      {
        code: "try { a(); } catch (error) { if (x) { return null; } throw error; }",
        filename: FILE,
        errors: [{ message: MESSAGE }],
      },
      {
        code: "try { a(); } catch (error) { return null; throw error; }",
        filename: FILE,
        errors: [{ message: MESSAGE }],
      },
      { code: "try { a(); } catch (error) { console.log(error); }", filename: FILE, errors: [{ message: MESSAGE }] },
      { code: "try { a(); } catch (error) { other.log(error); }", filename: FILE, errors: [{ message: MESSAGE }] },
      {
        code: "try { a(); } catch (error) { if (x) { throw error; } return null; }",
        filename: FILE,
        errors: [{ message: MESSAGE }],
      },
      {
        code: "try { a(); } catch (error) { /* throw */ return null; }",
        filename: FILE,
        errors: [{ message: MESSAGE }],
      },
    ],
  });
});
