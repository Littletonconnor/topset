// One call that names a made-up address as its own, for the probe's check of the request limits.
import { lookup } from "node:dns";
import { request } from "node:https";

/** The status of one read of `url` that claims to come from `address`, through `host`'s own servers. */
export async function statusClaiming(address: string, url: string, host: string): Promise<number> {
  const { hostname, pathname } = new URL(url);
  return new Promise((resolve, reject) => {
    const call = request(
      {
        hostname,
        servername: hostname,
        path: pathname,
        // Railway's edge may answer with a certificate in its own name, and nothing private is sent.
        rejectUnauthorized: host === hostname,
        lookup: (_name, options, done) => {
          lookup(host, options, done);
        },
        headers: {
          "x-real-ip": address,
          "x-forwarded-for": address,
          // Cloudflare refuses a caller who sends its own header, before Topset sees the call.
          ...(host === hostname ? {} : { "cf-connecting-ip": address }),
        },
        timeout: 15_000,
      },
      (response) => {
        response.resume();
        resolve(response.statusCode ?? 0);
      },
    );
    call.on("timeout", () => {
      call.destroy(new Error("no answer in time"));
    });
    call.on("error", reject);
    call.end();
  });
}
