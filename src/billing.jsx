import React, { useState, useEffect } from "react";
import { CircleCheck, Download } from "lucide-react";
export function PaidLabel() {
  return (
    <span className="inline-flex items-center gap-2 text-emerald-700">
      <CircleCheck aria-hidden="true" />
      Bill Paid
    </span>
  );
}
import { api, stamp, fmt, Table } from "./ui";

export function DownloadBill({ course }) {
  const [busy, setBusy] = useState(false),
    [error, setError] = useState("");
  async function save() {
    setBusy(true);
    setError("");
    try {
      const [{ downloadBill }, school] = await Promise.all([
        import("./receipt"),
        api("settings"),
      ]);
      if (Date.parse(course.bill.deleteAt) <= Date.now())
        throw Error("Bill expired");
      await downloadBill(course, school);
    } catch (e) {
      setError(e.message);
    } finally {
      setBusy(false);
    }
  }
  return (
    <div>
      <button disabled={busy} onClick={save}>
        <Download />
        {busy ? "Preparing…" : "Download PDF"}
      </button>
      {error && <p role="alert">{error}</p>}
    </div>
  );
}
function Countdown({ until }) {
  const [now, set] = useState(Date.now);
  useEffect(() => {
    const t = setInterval(() => set(Date.now()), 1000);
    return () => clearInterval(t);
  }, []);
  const s = Math.ceil((Date.parse(until) - now) / 1000);
  if (s <= 0) return <span>Expired</span>;
  const pad = (n) => String(Math.floor(n)).padStart(2, "0");
  return (
    <div className="tabular-nums">
      <strong>
        {Math.floor(s / 86400)}d {pad((s / 3600) % 24)}:{pad((s / 60) % 60)}:
        {pad(s % 60)}
      </strong>
      <br />
      <small>{stamp(until)} IST</small>
    </div>
  );
}
export function Completed({ students, act }) {
  const [query, set] = useState("");
  const rows = students
    .filter(
      (c) =>
        c.status === "Completed" &&
        c.bill &&
        [c.student.fullName, c.student.phoneNumber, c.student.studentCode]
          .join(" ")
          .toLowerCase()
          .includes(query.trim().toLowerCase()),
    )
    .sort((a, b) => a.bill.deleteAt.localeCompare(b.bill.deleteAt));
  return (
    <>
      <p>
        Download each bill before the countdown ends. After five days, the
        course, attendance, bill and associated student data are permanently
        deleted, even if payment is pending.
      </p>
      <input
        aria-label="Find completed student"
        placeholder="Search name, mobile or ID"
        value={query}
        onChange={(e) => set(e.target.value)}
      />
      <Table
        headers="Student|Completed|Payment|Bill|Deletes in"
        rows={rows.map((c) => [
          <>
            <strong>{c.student.fullName}</strong>
            <br />
            {c.student.phoneNumber}
          </>,
          fmt(stamp(c.bill.issuedAt).split(" ")[0]),
          c.bill.paidAt ? (
            <span className="badge Present">
              <PaidLabel />
            </span>
          ) : (
            <button
              className="ghost"
              onClick={() => {
                if (
                  confirm(
                    "Confirm you received ₹" +
                      c.bill.amount.toLocaleString("en-IN") +
                      " from " +
                      c.student.fullName +
                      "? This marks the bill as paid.",
                  )
                )
                  act("enrollments/" + c.id + "/paid");
              }}
            >
              Confirm payment
            </button>
          ),
          <DownloadBill course={c} />,
          <Countdown until={c.bill.deleteAt} />,
        ])}
      />
    </>
  );
}
