/**
 * "Learn more" targets (WI-06f): an algorithm's `docsSlug` (`learn/<registry id>`) opens the first
 * lesson, in curriculum order, that teaches the algorithm, or the module that owns it on the Learn
 * index while no lesson does.
 */
import { CURRICULUM, moduleTitle } from './curriculum';
import type { Curriculum, LessonInfo, ModuleInfo } from './types';

export type LearnTarget =
  | { readonly kind: 'lesson'; readonly module: ModuleInfo; readonly lesson: LessonInfo }
  | { readonly kind: 'module'; readonly module: ModuleInfo };

const PREFIX = 'learn/';

export function resolveDocsSlug(
  slug: string,
  curriculum: Curriculum = CURRICULUM,
): LearnTarget | null {
  if (!slug.startsWith(PREFIX)) return null;
  const id = slug.slice(PREFIX.length);
  for (const module of curriculum) {
    const lesson = module.lessons.find((l) => l.algorithms?.includes(id));
    if (lesson) return { kind: 'lesson', module, lesson };
  }
  const module = curriculum.find((m) => m.algorithms.includes(id));
  return module ? { kind: 'module', module } : null;
}

/** The id of a module's heading on the Learn index, which module links jump to. */
export function moduleAnchor(module: ModuleInfo): string {
  return `module-${module.id}`;
}

/** What a link to the target says: the lesson's title, or the module's numbered title. */
export function targetTitle(target: LearnTarget): string {
  return target.kind === 'lesson' ? target.lesson.title : moduleTitle(target.module);
}

/**
 * The summary of a collapsed "Learn more" section: the title when every slug leads to one place,
 * otherwise how many places ("2 lessons", or "3 links" when a module is among them).
 */
export function learnMoreSummary(slugs: readonly string[]): string | undefined {
  const targets = new Map<string, LearnTarget>();
  for (const slug of slugs) {
    const t = resolveDocsSlug(slug);
    if (t) targets.set(t.kind === 'lesson' ? t.lesson.id : t.module.id, t);
  }
  const all = [...targets.values()];
  const [first] = all;
  if (!first) return undefined;
  if (all.length === 1) return targetTitle(first);
  const noun = all.every((t) => t.kind === 'lesson') ? 'lessons' : 'links';
  return `${String(all.length)} ${noun}`;
}
