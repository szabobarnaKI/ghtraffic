*! version 0.2.1  26dec2026
*! ghtraffic: views and clones of GitHub repositories in the last 14 days
*!            (Insights > Traffic)
*! Uses Stata's built-in Java

program define ghtraffic, rclass
    version 17
    * testdir() is for test_ghtraffic.do only (no network)
    syntax [, USER(string) REPOs(string) TOKENfile(string) TESTDIR(string) ]

    di as txt "ghtraffic version 0.2.1"

    * --- download; Java fills gt_n, gt_row1, gt_row2, ... -----------------
    local gt_pwd     `"`c(pwd)'"'
    local gt_user    `"`user'"'
    local gt_repos   `"`repos'"'
    local gt_tokfile `"`tokenfile'"'
    local gt_testdir `"`testdir'"'
    local gt_rc      "677"
    local gt_n       "0"
    local gt_ok      ""
    local gt_failed  ""
    java: GhTraffic.run();
    if `gt_rc' != 0 exit `gt_rc'

    * --- display and collect in a matrix (most viewed first) --------------
    tempname T
    matrix `T' = J(`gt_n', 4, .)
    matrix colnames `T' = views visitors clones cloners
    local rows   ""
    local views  0
    local clones 0

    di
    di as txt "GitHub traffic, last 14 days"
    di as txt "{hline 31}{c TT}{hline 40}"
    di as txt %-31s "Repository" "{c |}" %10s "Views" %10s "Visitors" ///
        %10s "Clones" %10s "Cloners"
    di as txt "{hline 31}{c +}{hline 40}"
    forvalues i = 1/`gt_n' {
        local full : word `i' of `gt_ok'
        local name = substr("`full'", strpos("`full'", "/") + 1, .)
        forvalues j = 1/4 {
            local x`j' : word `j' of `gt_row`i''
            matrix `T'[`i', `j'] = `x`j''
        }
        local views  = `views'  + `x1'
        local clones = `clones' + `x3'
        local rname  = strtoname("`name'")
        local rows "`rows' `rname'"
        di as txt %-31s abbrev("`name'", 30) "{c |}" ///
            as res %10.0f `x1' %10.0f `x2' %10.0f `x3' %10.0f `x4'
    }
    di as txt "{hline 31}{c +}{hline 40}"
    di as txt %-31s "Total" "{c |}" as res %10.0f `views' %10s "" %10.0f `clones'
    di as txt "{hline 31}{c BT}{hline 40}"
    matrix rownames `T' = `rows'

    return local failed   "`gt_failed'"
    return local repos    "`gt_ok'"
    return scalar clones  = `clones'
    return scalar views   = `views'
    return scalar N_repos = `gt_n'
    return matrix traffic = `T'
end

java:

import com.stata.sfi.Macro;
import com.stata.sfi.SFIToolkit;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URI;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class GhTraffic {

    // state of one call (static fields: no nested classes under Stata's JShell)
    static int errRc, status;
    static String token, message;
    static Path testdir;

    static String loc(String name) {
        String s = Macro.getLocal(name);
        return s == null ? "" : s.trim();
    }

    // called from Stata with  java: GhTraffic.run();
    public static void run() {
        int rc = 0;
        errRc = 677;
        try { collect(); }
        catch (Throwable t) {
            String m = t.getMessage();
            SFIToolkit.errorln("ghtraffic: " + (m == null ? t.toString() : t instanceof java.io.IOException
                ? t.toString() + " (check the internet connection and proxy)" : m));
            rc = errRc;
        }
        Macro.setLocal("gt_rc", Integer.toString(rc));
    }

    static void fail(int rc, String msg) throws Exception {
        errRc = rc;
        throw new Exception(msg);
    }

    static void collect() throws Exception {
        System.setProperty("java.net.useSystemProxies", "true");
        Path pwd = Paths.get(loc("gt_pwd"));
        String td = loc("gt_testdir");
        testdir = td.isEmpty() ? null : pwd.resolve(td);
        token = testdir == null ? readToken(pwd) : "";

        // ---- which repositories ----
        String user = loc("gt_user");
        String named = loc("gt_repos");
        boolean needUser = named.isEmpty();
        for (String r : named.split("\\s+")) if (!r.contains("/")) needUser = true;
        if (user.isEmpty() && needUser) {
            user = text(must("user"), "login");
            if (user == null) fail(677, "GitHub did not return the user name; specify user()");
        }
        List<String> objs = new ArrayList<String>();
        boolean auth = false;
        StringBuilder failed = new StringBuilder();
        if (named.isEmpty()) {
            // this address lists public repositories only
            for (int page = 1; ; page++) {
                List<String> o = objects(must("users/" + user + "/repos?type=owner&per_page=100&page=" + page));
                objs.addAll(o);
                if (o.size() < 100) break;
            }
            if (objs.isEmpty()) fail(677, "no public repositories found for " + user);
        } else {
            for (String r : named.split("\\s+")) {
                String full = r.contains("/") ? r : user + "/" + r;
                String j = get("repos/" + full);
                if (j == null) auth |= skip(full, failed);
                else objs.add(j);
            }
        }

        // ---- traffic of each ----
        // sorted: most views first, then name
        List<String> names = new ArrayList<String>();
        List<long[]> rows = new ArrayList<long[]>();
        for (String obj : objs) {
            String full = text(obj, "full_name");
            if (full == null) continue;
            String views = get("repos/" + full + "/traffic/views");
            String clones = views == null ? null : get("repos/" + full + "/traffic/clones");
            if (clones == null) { auth |= skip(full, failed); continue; }

            long[] x = new long[4];
            totals(views, x, 0);
            totals(clones, x, 2);
            int at = 0;
            while (at < rows.size() && (rows.get(at)[0] > x[0]
                || (rows.get(at)[0] == x[0] && names.get(at).compareToIgnoreCase(full) < 0))) at++;
            rows.add(at, x);
            names.add(at, full);
        }
        if (auth) SFIToolkit.errorln("(the token needs the repository permission Administration: read-only,"
            + " and access to each repository)");
        if (rows.isEmpty()) fail(677, "no traffic data could be read");

        for (int i = 0; i < rows.size(); i++) {
            long[] x = rows.get(i);
            Macro.setLocal("gt_row" + (i + 1), x[0] + " " + x[1] + " " + x[2] + " " + x[3]);
        }
        Macro.setLocal("gt_n", Integer.toString(rows.size()));
        Macro.setLocal("gt_ok", String.join(" ", names));
        Macro.setLocal("gt_failed", failed.toString().trim());
    }

    static boolean skip(String full, StringBuilder failed) {
        SFIToolkit.errorln("ghtraffic: " + full + " skipped (HTTP " + status
            + (message == null ? "" : ": " + message) + ")");
        failed.append(failed.length() > 0 ? " " : "").append(full);
        return status == 403 || status == 404;
    }

    // 14-day totals of {"count":n,"uniques":n,"views":[one object per day]}
    static void totals(String json, long[] x, int k) throws Exception {
        int a = json.indexOf('['), b = json.lastIndexOf(']');
        if (a < 0 || b < a) fail(677, "unexpected answer from GitHub");
        String head = json.substring(0, a) + json.substring(b + 1);
        x[k] = number(head, "count");
        x[k + 1] = number(head, "uniques");
    }

    // ---- token: tokenfile(), else GHTRAFFIC_TOKEN, else ~/.ghtraffic_token ----
    static String readToken(Path pwd) throws Exception {
        String f = loc("gt_tokfile");
        Path p;
        if (!f.isEmpty()) p = pwd.resolve(f);
        else {
            String e = System.getenv("GHTRAFFIC_TOKEN");
            if (e != null && !e.trim().isEmpty()) return checked(e.trim(), "GHTRAFFIC_TOKEN");
            p = Paths.get(System.getProperty("user.home"), ".ghtraffic_token");
            // Notepad likes to add .txt
            if (!Files.exists(p)) {
                Path q = Paths.get(p.toString() + ".txt");
                if (Files.exists(q)) p = q;
            }
        }
        if (!Files.exists(p)) fail(601, "no GitHub token: file " + p + " not found (see help ghtraffic)");
        String t = new String(Files.readAllBytes(p), StandardCharsets.UTF_8).replace("\uFEFF", "").trim();
        if (t.isEmpty()) fail(198, "the token file " + p + " is empty");
        return checked(t, "the token file " + p);
    }

    // Java's own message for a malformed header would repeat the token
    static String checked(String t, String where) throws Exception {
        if (!t.matches("[A-Za-z0-9_]+")) fail(198, where + " must hold the token only: one line, no blanks or quotes");
        return t;
    }

    // ---- GitHub: the answer, or null with status/message set ----
    static String get(String path) throws Exception {
        message = null;
        if (testdir != null) {
            String n = path.replaceAll("[?].*", "").replace('/', '_') + ".json";
            Path p = testdir.resolve(n);
            status = Files.exists(p) ? 200 : 404;
            return status == 200 ? new String(Files.readAllBytes(p), StandardCharsets.UTF_8) : null;
        }
        HttpURLConnection c = (HttpURLConnection)
            URI.create("https://api.github.com/" + path).toURL().openConnection();
        c.setConnectTimeout(20000);
        c.setReadTimeout(60000);
        c.setRequestProperty("Authorization", "Bearer " + token);
        c.setRequestProperty("Accept", "application/vnd.github+json");
        c.setRequestProperty("X-GitHub-Api-Version", "2022-11-28");
        c.setRequestProperty("User-Agent", "stata-ghtraffic");
        status = c.getResponseCode();
        String body = readAll(status < 400 ? c.getInputStream() : c.getErrorStream());
        if (status == 200) return body;
        message = text(body, "message");
        if (status == 401) fail(677, "GitHub rejected the token (expired, mistyped or revoked)");
        return null;
    }

    static String must(String path) throws Exception {
        String s = get(path);
        if (s == null) fail(677, "GitHub returned HTTP " + status + " for " + path
            + (message == null ? "" : ": " + message));
        return s;
    }

    static String readAll(InputStream in) throws Exception {
        if (in == null) return "";
        try (InputStream is = in) {
            ByteArrayOutputStream b = new ByteArrayOutputStream();
            byte[] buf = new byte[8192];
            int n;
            while ((n = is.read(buf)) > 0) b.write(buf, 0, n);
            return new String(b.toByteArray(), StandardCharsets.UTF_8);
        }
    }

    // ---- small JSON helpers (first match of a key; top-level objects of an array) ----
    static String text(String json, String key) {
        Matcher m = Pattern.compile("\"" + key + "\"\\s*:\\s*\"([^\"]*)\"").matcher(json);
        return m.find() ? m.group(1) : null;
    }

    static long number(String json, String key) throws Exception {
        Matcher m = Pattern.compile("\"" + key + "\"\\s*:\\s*([0-9]+)").matcher(json);
        if (!m.find()) fail(677, "unexpected answer from GitHub (no " + key + ")");
        return Long.parseLong(m.group(1));
    }

    static List<String> objects(String json) {
        List<String> out = new ArrayList<String>();
        int depth = 0, start = -1;
        boolean inStr = false, esc = false;
        for (int i = 0; i < json.length(); i++) {
            char ch = json.charAt(i);
            if (inStr) {
                if (esc) esc = false;
                else if (ch == '\\') esc = true;
                else if (ch == '"') inStr = false;
                continue;
            }
            if (ch == '"') inStr = true;
            else if (ch == '{') { if (depth == 0) start = i; depth++; }
            else if (ch == '}') { depth--; if (depth == 0 && start >= 0) out.add(json.substring(start, i + 1)); }
        }
        return out;
    }
}

end
