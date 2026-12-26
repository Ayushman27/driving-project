import { PDFDocument, StandardFonts, rgb } from "pdf-lib";
import { fmt, stamp } from "./ui";

export async function downloadBill(c, school) {
  const b = c.bill,
    paid = !!b.paidAt;
  const doc = await PDFDocument.create();
  const page = doc.addPage([595, 842]);
  const normal = await doc.embedFont(StandardFonts.Helvetica);
  const bold = await doc.embedFont(StandardFonts.HelveticaBold);
  const navy = rgb(0.06, 0.16, 0.3),
    muted = rgb(0.32, 0.39, 0.48),
    white = rgb(1, 1, 1);
  const box = (y, height, color) =>
    page.drawRectangle({ x: 0, y, width: 595, height, color });
  const line = (text, y, size = 12, x = 44, font = normal, color = navy) =>
    page.drawText(text, { x, y, size, font, color });
  // Use the browser's script shaping and font fallback for Indian names and addresses.
  async function field(value, y, size = 13, x = 44, width = 507) {
    if (!value) return;
    const text = value.replace(/\s+/g, " ");
    if (/^[ -~]+$/.test(text) && normal.widthOfTextAtSize(text, size) <= width)
      return line(text, y, size, x);
    const canvas = document.createElement("canvas");
    const ctx = canvas.getContext("2d");
    canvas.width = width * 3;
    canvas.height = 3 * size * 5;
    ctx.scale(3, 3);
    ctx.fillStyle = "#10294b";
    ctx.font = size + "px Inter, sans-serif";
    const rows = [""];
    for (const char of text) {
      if (ctx.measureText(rows.at(-1) + char).width > width) rows.push("");
      rows[rows.length - 1] += char;
    }
    rows.forEach((r, i) => ctx.fillText(r, 0, size + i * size * 1.25));
    const image = await doc.embedPng(canvas.toDataURL());
    page.drawImage(image, { x, y: y - size * 4, width, height: size * 5 });
  }
  const date = (t) => fmt(stamp(t).split(" ")[0]);
  const number = String(b.id).padStart(6, "0");
  doc.setTitle(
    "Padmalaya | " + (paid ? "Bill Paid" : "Course bill") + " #" + number,
  );
  box(726, 116, navy);
  box(722, 4, rgb(1, 0.74, 0.12));
  line("Padmalaya Driving Training School", 778, 25, 44, bold, white);
  line("DRIVING TRAINING   /   15 SESSIONS", 749, 10, 44, normal, white);
  await field(school.address, 697, 10);
  await field(school.contact, 641, 10);
  line(
    paid ? "Bill Paid" : "Course bill",
    559,
    26,
    44,
    bold,
    paid ? rgb(0.03, 0.43, 0.31) : navy,
  );
  line("Bill #" + number, 572, 13, 396, bold);
  line("Issued " + date(b.issuedAt), 551, 11, 396, normal, muted);
  line("STUDENT NAME", 505, 10, 44, bold, muted);
  await field(b.studentName, 480, 17);
  line("Student ID   " + b.studentCode, 418);
  line("COURSE DETAILS", 370, 10, 44, bold, muted);
  line("Driving training course", 340, 17, 44, bold);
  line("15 completed sessions   /   30 minutes per session", 314);
  line("Completed on " + date(b.issuedAt) + " (IST)", 288);
  page.drawRectangle({
    x: 44,
    y: 175,
    width: 507,
    height: 75,
    color: paid ? rgb(0.91, 0.98, 0.94) : rgb(0.93, 0.96, 0.99),
  });
  line(paid ? "Amount paid" : "Amount due", 205, 15, 62, bold);
  line("INR " + b.amount.toLocaleString("en-IN") + ".00", 204, 20, 395, bold);
  if (paid) {
    const green = rgb(0.02, 0.47, 0.3);
    page.drawCircle({ x: 54, y: 148, size: 9, color: green });
    const joint = { x: 53, y: 145 };
    page.drawLine({
      start: { x: 49.5, y: 148.5 },
      end: joint,
      thickness: 2,
      color: white,
    });
    page.drawLine({
      start: joint,
      end: { x: 59, y: 151 },
      thickness: 2,
      color: white,
    });
    line("Bill Paid", 143, 14, 71, bold, green);
    line(
      "Payment confirmed on " + date(b.paidAt) + " (IST)",
      121,
      12,
      44,
      normal,
      muted,
    );
  } else {
    line("Payment has not been confirmed.", 144, 12, 44, normal, muted);
  }
  line("Padmalaya Driving Training School", 49, 11, 44, bold);
  const url = URL.createObjectURL(
    new Blob([await doc.save()], { type: "application/pdf" }),
  );
  const link = document.createElement("a");
  link.href = url;
  link.download = "Padmalaya-" + (paid ? "Paid-" : "Bill-") + number + ".pdf";
  link.click();
  setTimeout(() => URL.revokeObjectURL(url), 60000);
}
