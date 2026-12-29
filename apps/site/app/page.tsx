import Image, { type StaticImageData } from "next/image";
import hear from "@/images/hear.jpg";
import monkey from "@/images/monkey-sun.jpg";
import use from "@/images/use.jpg";
import write from "@/images/write.jpg";
import { chapters } from "@/lib/chapters";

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
    <main>
      <section className="hero">
        <Image className="hero-art" src={monkey} alt="The young Monkey King, grinning, in front of a huge pale sun" preload sizes="(max-width: 760px) 100vw, 60vw" />
        <div className="hero-text">
          <h1>Learn Mandarin by living the great Chinese stories</h1>
          <p>TuiLaoShi is a painted 3D game. You hear a word, write it by hand, and use it to get through the scene. In the first story, you are the Monkey King.</p>
          <p className="soon">Coming to iPhone and iPad</p>
        </div>
      </section>

      <section className="fire" aria-labelledby="how">
        <h2 id="how">Every new word does something</h2>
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
        <ol className="chapters">
          {chapters.map((c) => (
            <li key={c.zh}>
              <Image src={c.picture} alt={c.alt} sizes="(max-width: 560px) 100vw, (max-width: 1000px) 50vw, 25vw" />
              <h3>
                <span lang="zh-Hans">{c.zh}</span>
                <span className="py" lang="zh-Latn">{c.py}</span>
              </h3>
              <p>{c.en}</p>
            </li>
          ))}
        </ol>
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
