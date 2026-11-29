import { generators, postprocessors, solvers, type AlgorithmMeta } from '@maze/core';
import { describe, expect, it } from 'vitest';
import { CURRICULUM } from './curriculum';
import { learnMoreSummary, resolveDocsSlug } from './learnLinks';
import type { LessonContent } from './types';

const ALL: readonly AlgorithmMeta[] = [
  ...generators.all,
  ...solvers.all,
  ...postprocessors.all,
].map((a) => a.meta);
const REGISTERED = new Set(ALL.map((m) => m.id));

/** The algorithms a lesson's demo runs (its generator and solvers). */
function demoAlgorithms(content: LessonContent): string[] {
  const { demo } = content;
  switch (demo.kind) {
    case 'solve':
      return [demo.generatorId, demo.solverId];
    case 'pair':
      return [demo.generatorId, ...demo.solverIds, ...(demo.braid > 0 ? ['braid'] : [])];
    case 'generate':
    case 'graph':
      return [demo.generatorId];
  }
}

describe('Learn more links (docsSlug, WI-06f)', () => {
  it.each(ALL.map((m) => [m.docsSlug] as const))('%s resolves to a lesson or a module', (slug) => {
    expect(resolveDocsSlug(slug)).not.toBeNull();
  });

  it('every algorithm belongs to exactly one module', () => {
    const owners = [...REGISTERED].map(
      (id) => [id, CURRICULUM.filter((m) => m.algorithms.includes(id)).map((m) => m.id)] as const,
    );
    expect(owners.filter(([, mods]) => mods.length !== 1)).toEqual([]);
  });

  it('modules and lessons list registered algorithms only', () => {
    const listed = CURRICULUM.flatMap((m) => [
      ...m.algorithms,
      ...m.lessons.flatMap((l) => l.algorithms ?? []),
    ]);
    expect(listed.filter((id) => !REGISTERED.has(id))).toEqual([]);
  });

  it('a lesson teaches an algorithm its demo runs, or one its module owns', async () => {
    const stray: string[] = [];
    for (const module of CURRICULUM) {
      for (const lesson of module.lessons) {
        const ran = demoAlgorithms(await lesson.load());
        for (const id of lesson.algorithms ?? []) {
          if (!ran.includes(id) && !module.algorithms.includes(id))
            stray.push(`${lesson.id}: ${id}`);
        }
      }
    }
    expect(stray).toEqual([]);
  });

  it('opens the first lesson that teaches the algorithm, in curriculum order', () => {
    expect(resolveDocsSlug('learn/bfs')).toMatchObject({
      kind: 'lesson',
      lesson: { id: 'm3-frontier-ring' },
    });
    // M3 "DFS or BFS?" also teaches DFS, but M2's lesson comes first.
    expect(resolveDocsSlug('learn/dfs')).toMatchObject({
      kind: 'lesson',
      lesson: { id: 'm2-dfs-dives' },
    });
    expect(resolveDocsSlug('learn/greedy-best-first')).toMatchObject({
      kind: 'lesson',
      lesson: { id: 'm7-astar-vs-greedy' },
    });
  });

  it('falls back to the owning module, planned or not', () => {
    expect(resolveDocsSlug('learn/wall-follower')).toMatchObject({
      kind: 'module',
      module: { id: 'm8', lessons: [] },
    });
    expect(resolveDocsSlug('learn/dead-end-filling')).toMatchObject({
      kind: 'module',
      module: { id: 'm1' },
    });
  });

  it('rejects slugs outside learn/ and unknown algorithms', () => {
    expect(resolveDocsSlug('docs/bfs')).toBeNull();
    expect(resolveDocsSlug('learn/no-such-algorithm')).toBeNull();
    expect(resolveDocsSlug('bfs')).toBeNull();
  });

  it('summarises a section by its one target, or by how many places it links', () => {
    expect(learnMoreSummary([])).toBeUndefined();
    expect(learnMoreSummary(['learn/bfs'])).toBe('The frontier is a ring');
    expect(learnMoreSummary(['learn/bfs', 'learn/bfs'])).toBe('The frontier is a ring');
    // A* and greedy best-first share their lesson.
    expect(learnMoreSummary(['learn/astar', 'learn/greedy-best-first'])).toBe(
      'A* counts the cost so far',
    );
    expect(learnMoreSummary(['learn/bfs', 'learn/dfs'])).toBe('2 lessons');
    expect(learnMoreSummary(['learn/bfs', 'learn/pledge'])).toBe('2 links');
    expect(learnMoreSummary(['learn/pledge'])).toBe('M8 Solving without a map');
  });
});
