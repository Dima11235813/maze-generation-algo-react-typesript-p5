import { RouterProvider, createMemoryHistory } from '@tanstack/react-router';
import { render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { beforeEach, describe, expect, it } from 'vitest';
import { createAppRouter } from '../../app/router';
import { RendererFactoriesContext } from '../../maze/rendererFactories';
import { useLearnProgress } from '../../state/learnProgress';
import { usePrefs } from '../../state/prefs';
import { createFakeFactories } from '../../test/fakeRenderer';

function renderAt(path: string) {
  const router = createAppRouter(createMemoryHistory({ initialEntries: [path] }));
  render(
    <RendererFactoriesContext.Provider value={createFakeFactories()}>
      <RouterProvider router={router} />
    </RendererFactoriesContext.Provider>,
  );
  return router;
}

/** A collapsible page section by its header button's name ("Learn more ..."). */
async function learnSection() {
  const header = await screen.findByRole('button', { name: /^Learn more/ });
  const body = document.getElementById(header.getAttribute('aria-controls') ?? '');
  if (!body) throw new Error('the Learn more section has no body');
  return { header, body };
}

describe('"Learn more" links (WI-06f)', () => {
  beforeEach(() => {
    localStorage.clear();
    usePrefs.getState().reset();
    useLearnProgress.getState().clear();
  });

  it("Watch links the chosen solver's lesson and opens it", async () => {
    const user = userEvent.setup();
    usePrefs.getState().set('solverId', 'bfs');
    const router = renderAt('/watch?seed=learn-more');
    const { header, body } = await learnSection();
    expect(header).toHaveTextContent('The frontier is a ring');
    const link = within(body).getByRole('link', {
      name: 'Learn more about Breadth-First Search: The frontier is a ring',
    });
    expect(link).toHaveAttribute('href', '/learn/m3-frontier-ring');

    await user.click(link);
    await waitFor(() => expect(router.state.location.pathname).toBe('/learn/m3-frontier-ring'));
    expect(
      await screen.findByRole('heading', { level: 1, name: 'The frontier is a ring' }),
    ).toBeInTheDocument();
  });

  it("Race lists one link per racer's solver", async () => {
    renderAt('/race?seed=learn-more&agents=bfs,astar,greedy-best-first&size=12');
    const { header, body } = await learnSection();
    // A* and greedy best-first share a lesson; the section names how many places it links.
    expect(header).toHaveTextContent('2 lessons');
    const list = within(body).getByRole('list', { name: 'Lessons for these algorithms' });
    const links = within(list).getAllByRole('link');
    expect(links.map((a) => a.getAttribute('href'))).toEqual([
      '/learn/m3-frontier-ring',
      '/learn/m7-astar-vs-greedy',
      '/learn/m7-astar-vs-greedy',
    ]);
    expect(links[2]).toHaveAccessibleName(
      'A* counts the cost so far, for Greedy Best-First Search',
    );
  });

  it('an Explore card links a planned module, and the Learn index focuses its heading', async () => {
    const user = userEvent.setup();
    const router = renderAt('/explore');
    const card = (await screen.findAllByTestId('algorithm-card')).find(
      (c) => c.dataset.algorithmId === 'wall-follower',
    );
    if (!card) throw new Error('no Wall Follower card');
    const link = within(card).getByRole('link', {
      name: 'M8 Solving without a map (planned), for Wall Follower',
    });
    expect(link).toHaveAttribute('href', '/learn#module-m8');

    await user.click(link);
    await waitFor(() => expect(router.state.location.pathname).toBe('/learn'));
    const heading = await screen.findByRole('heading', {
      level: 2,
      name: 'M8 Solving without a map',
    });
    await waitFor(() => expect(heading).toHaveFocus());
  });
});
