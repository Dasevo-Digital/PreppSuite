# Request to NL-Alert

Draft of a letter asking the Dutch authorities whether the app may show
NL-Alert messages, and from which address (#531). Written, not sent. Sending
it is up to you. In English, because it goes to the Netherlands.

## Why ask

For households in the Netherlands the app only fetches the weather
(MeteoAlarm). NL-Alert messages can be read as JSON at
`https://api.public-warning.app/api/v1/providers/nl-alert/alerts`, which on
27 December 2026 returned 20 messages with text, start, end and area. What
could not be found is who runs that address and on what terms:

- The host has no home page, no documentation and no terms.
- The pages of nl-alert.nl read that day do not name it.
- nl-alert.nl puts the texts of its own website under CC0. That says nothing
  about another host, nor about how often it may be asked.

An address nobody answers for can disappear or change without notice, and a
warning that silently stops arriving is worse than none that was promised.
Nothing is built without an answer.

## To whom

| | |
|---|---|
| **[Contact form on nl-alert.nl, "Contact"]** | The page names the National Coordinator for Counterterrorism and Security (NCTV) as the postal address for NL-Alert. |

Any address stays out of this file, as does the sender below:
`tool/repo_privacy_check.sh` refuses every e-mail address in the repository.

## What to decide before sending

1. **Sender.** The placeholders below stay in this file. The version ready
   to send is kept outside the repository.
2. **Language.** The contact form is in Dutch. The letter can go in English;
   a Dutch first sentence would help it reach the right desk.
3. **Length.** The form takes one question at a time. If it refuses the
   letter, send question 1 first and offer the rest.

## The letter

---

**Subject:** Showing NL-Alert messages in PreppSuite, a free emergency
preparedness app: which source may we use?

Dear NL-Alert team,

PreppSuite is a free app for household emergency preparedness: supplies,
emergency plan, official warnings, first aid and a map. It has no
advertising, no accounts, no purchases and no usage tracking; the
household's data stays on its own devices. It runs on Android, iOS, macOS,
Windows and Linux, in German, English and Spanish. Its source code can be
read at https://github.com/Dasevo-Digital/PreppSuite.

In Germany the app shows the warnings of the Federal Office of Civil
Protection, in Sweden those of Krisinformation.se. In the Netherlands it
shows weather warnings only, says so plainly, and links to nl-alert.nl.

**What we would like to do.** Show current NL-Alert messages to households
that have chosen the Netherlands as their country, in addition to the
message on their phones and never as a replacement for it.

We found the messages at api.public-warning.app, but not who operates that
address or whether others may use it. So we have not used it, and we would
like to ask first.

**Our questions**

1. Is there an official source of NL-Alert messages that apps like ours may
   read? Is api.public-warning.app that source, and who runs it?
2. On what terms may we use it, and how should we name the source?
3. How often may a device ask? Our app asks at most every 15 minutes, each
   device for itself, with no server of ours in between. We can ask less
   often.
4. How do we recognise test messages, such as those in June and December,
   and updates and cancellations?
5. How would we learn of a change to the address or the format?

**How we would show them**

- The text unchanged, with its time, its area, NL-Alert as the source and a
  link to nl-alert.nl.
- The whole country is fetched every time. Whether a message concerns the
  household is decided on the device, so you would receive no location.
- Test messages are not shown as warnings, and a message ends when you end
  it.
- If the source cannot be reached, the app says so and does not claim that
  there is no alert.

We will not build any of this before your answer. We are glad to send you
pictures of how it would look.

Kind regards,

\<Name\>
\<Address\>
\<E-mail\>

---

## What happens then

With permission, the source is built after the pattern of
`krisinformation_client.dart`, with the terms recorded in
`docs/warning-feeds.md` and words of its own in `warning_coverage.dart`.
Without it, the app stays with the weather warnings and the link to
nl-alert.nl.
