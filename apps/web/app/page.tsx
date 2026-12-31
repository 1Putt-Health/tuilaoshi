import type { CSSProperties } from "react";
import Image, { type StaticImageData } from "next/image";
import fight from "@/images/fight.jpg";
import hear from "@/images/hear.jpg";
import monkey from "@/images/monkey-sun.jpg";
import use from "@/images/use.jpg";
import write from "@/images/write.jpg";
import { chapters } from "@/lib/chapters";
import { Pad } from "./scene/Pad";
import { Stage } from "./scene/Stage";

const steps: { title: string; text: string; picture: StaticImageData; alt: string }[] = [
  {
    title: "Hear it",
    text: "The furnace door shuts and the fire comes: 火 (huǒ). The lines are spoken, with pinyin and English under them.",
    picture: hear,
    alt: "The Monkey King and the scribe among flames, with the line 火！很热！ (huǒ! hěn rè!), Fire! It is so hot!",
  },
  {
    title: "Write it",
    text: "The scribe takes out the brush, and you trace the strokes with your finger.",
    picture: write,
    alt: "The character 火, half of it already traced, glowing over the furnace floor",
  },
  {
    title: "Use it",
    text: "Now the words matter. Find the wind, 风 (fēng), and stand where the fire can’t reach.",
    picture: use,
    alt: "The Monkey King in a ring of clear floor, with the task 风在哪儿？ (fēng zài nǎr?), Stand where the wind blows!",
  },
];

export default function Home() {
  return (
    <main className="home">
      <Stage />
      <section className="hero" data-scene="hero">
        <Image className="hero-art" src={monkey} alt="The young Monkey King, grinning, in front of a huge pale sun" loading="eager" sizes="(max-width: 760px) 100vw, 60vw" />
        <div className="hero-text">
          <h1>The video game that teaches you Mandarin</h1>
          <p>Play through the great Chinese stories in a painted 3D world, and use every word you learn to win. In the first story, you are the Monkey King.</p>
          <p className="soon">Coming to iPhone and iPad</p>
        </div>
      </section>

      <section className="play" aria-labelledby="play">
        <Image className="tilt" src={fight} alt="A fight in the Dragon King’s palace: the Monkey King dodges two giant crabs as the word 左 (zuǒ), left, appears, with hearts at the top and buttons to jump and hit" sizes="(max-width: 1000px) 100vw, 62vw" />
        <div>
          <h2 id="play">Run, jump and fight in Chinese</h2>
          <p>Two crabs charge. The scribe shouts 左 (zuǒ), left, and you dodge left. Fill the brush with ink, write a power word, and strike.</p>
        </div>
      </section>

      <section className="word" data-scene="word" aria-labelledby="how">
        <div>
          <h2 id="how">Every new word does something</h2>
          <p>Try one. Write the word with your finger or your mouse, and see what it does.</p>
        </div>
        <Pad />
      </section>

      <section className="fire" aria-labelledby="game">
        <h2 id="game">In the game, you hear it, write it and use it</h2>
        <ol className="steps">
          {steps.map((s) => (
            <li key={s.title}>
              <Image src={s.picture} alt={s.alt} sizes="(max-width: 760px) 100vw, 33vw" />
              <h3>{s.title}</h3>
              <p>{s.text}</p>
            </li>
          ))}
        </ol>
      </section>

      <section className="road" id="stories" aria-labelledby="chapters-title">
        <h2 id="chapters-title">The first story: Journey to the West</h2>
        <p className="lead">
          <span lang="zh-Hans">西游记</span> (Xīyóu Jì), in eight chapters, from the stone egg to the river of sand. More stories will follow.
        </p>
      </section>

      <section className="flight" data-scene="road" aria-label="The eight chapters">
        <div className="screen">
          <ol className="chapters">
            {chapters.map((c, i) => (
              <li key={c.zh} data-up={i === 0 || undefined}>
                <Image src={c.picture} alt={c.alt} sizes="(max-width: 560px) 100vw, (max-width: 1000px) 50vw, 25vw" />
                <h3>
                  <span lang="zh-Hans">{c.zh}</span>
                  <span className="py" lang="zh-Latn">{c.py}</span>
                </h3>
                <p>{c.en}</p>
              </li>
            ))}
          </ol>
          <nav className="way" aria-label="Chapters">
            {chapters.map((c, i) => (
              <a key={c.zh} href={`#chapter-${i + 1}`} aria-label={`Chapter ${i + 1}: ${c.en}`}>
                {i + 1}
              </a>
            ))}
          </nav>
        </div>
        {chapters.map((c, i) => (
          <span key={c.zh} id={`chapter-${i + 1}`} className="stop" style={{ "--i": i } as CSSProperties} />
        ))}
      </section>

      <section className="camp" aria-labelledby="ways">
        <h2 id="ways">Start small, or take the full story</h2>
        <div className="ways">
          <div>
            <h3>Start small</h3>
            <p>A few spoken words in each chapter, for someone new to Chinese.</p>
          </div>
          <div>
            <h3>Full story</h3>
            <p>Every chapter in simplified Chinese with pinyin and English, and the scribe’s newspaper to read after each chapter.</p>
          </div>
          <div>
            <h3>Study at camp</h3>
            <p>Spaced review brings words back just before you forget them. Vocabulary and grammar run from HSK 1 to 6.</p>
          </div>
        </div>
        <p className="plain">Two players can each keep a save. The chapters play without a connection. There are no ads and nothing to buy.</p>
      </section>
    </main>
  );
}
